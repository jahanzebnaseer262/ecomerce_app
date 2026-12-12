// Saving a delivery address (requires a logged-in user).
//
// POST { action: "save", cityId, street, postalCode, name, phone }
//   -> { address: {...} }
//
// The app may not write to the addresses table itself; this function checks
// everything first:
//  * the city must exist in geo_cities (its state and country come from it,
//    so they can never be made up or mismatched);
//  * the street must look like a real street address (house/street number,
//    words, no keyboard-mash);
//  * the postal code must match the country's format (Google libaddressinput
//    data), the state's prefix where known (e.g. US, Canada) and, in
//    Pakistan, the city's postal range (e.g. Lahore 54xxx);
//  * the name must be a first and last name;
//  * the mobile number must exist in that country (libphonenumber).

import { createClient } from "npm:@supabase/supabase-js@2";
import { parsePhoneNumberFromString } from "npm:libphonenumber-js@1/max";
import { describeError } from "../_shared/safepay.ts";
import { nameError, streetError } from "../_shared/address_rules.ts";

const cors = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

function reply(status: number, body: Record<string, unknown>): Response {
  return new Response(JSON.stringify(body), { status, headers: { ...cors, "Content-Type": "application/json" } });
}

function clean(value: unknown, max: number): string {
  return typeof value === "string" ? value.trim().replace(/\s+/g, " ").slice(0, max) : "";
}

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: cors });
  if (req.method !== "POST") return reply(405, { error: "Method not allowed." });

  try {
    const supabaseUrl = Deno.env.get("SUPABASE_URL")!;
    const userClient = createClient(supabaseUrl, Deno.env.get("SUPABASE_ANON_KEY")!, {
      global: { headers: { Authorization: req.headers.get("Authorization") ?? "" } },
      auth: { persistSession: false },
    });
    const { data: { user } } = await userClient.auth.getUser();
    if (!user) return reply(401, { error: "Please log in again." });

    // deno-lint-ignore no-explicit-any
    let body: any;
    try {
      body = await req.json();
    } catch {
      return reply(400, { error: "Invalid request." });
    }
    if (body?.action !== "save") return reply(400, { error: "Invalid request." });

    const db = createClient(supabaseUrl, Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!, {
      auth: { persistSession: false },
    });

    // Rate limit: at most 20 saved addresses per hour per customer
    const { data: limited, error: limitError } = await db.rpc("hit_rate_limit", {
      p_user: user.id, p_bucket: "address-save", p_max: 20, p_seconds: 3600,
    });
    if (limitError) throw limitError;
    if (limited === true) return reply(429, { error: "Too many addresses saved. Please try again later." });

    // The city decides the state and country.
    const cityId = Number(body?.cityId);
    if (!Number.isInteger(cityId)) return reply(400, { error: "Choose your city from the list." });
    const { data: city, error: cityError } = await db
      .from("geo_cities")
      .select("id, name, postal_prefixes, state:geo_states(id, name, postal_prefix, country:geo_countries(id, name, iso2, postal_regex))")
      .eq("id", cityId)
      .maybeSingle();
    if (cityError) throw cityError;
    // deno-lint-ignore no-explicit-any
    const state = (city as any)?.state, country = state?.country;
    if (!city || !state || !country) return reply(400, { error: "Choose your city from the list." });

    const street = clean(body?.street, 200);
    const streetProblem = streetError(street);
    if (streetProblem) return reply(400, { error: streetProblem });

    // Postal code
    let postalCode = clean(body?.postalCode, 20).toUpperCase();
    if (country.postal_regex) {
      if (!postalCode) return reply(400, { error: "Enter the postal code." });
      if (!new RegExp(`^(?:${country.postal_regex})$`, "i").test(postalCode)) {
        return reply(400, { error: `This is not a valid postal code for ${country.name}.` });
      }
      if (state.postal_prefix && !new RegExp(`^(?:${state.postal_prefix})`, "i").test(postalCode)) {
        return reply(400, { error: `This postal code does not belong to ${state.name}.` });
      }
      if (country.iso2 === "PK") {
        // The city's postal range, or else the province's
        let prefixes: string[] = (city.postal_prefixes ?? "").split("|").filter(Boolean);
        if (prefixes.length === 0) {
          const { data: codes, error } = await db.from("geo_pk_postcodes").select("code").eq("state_id", state.id);
          if (error) throw error;
          prefixes = [...new Set((codes ?? []).map((c: { code: string }) => c.code.slice(0, 2)))];
        }
        if (prefixes.length > 0 && !prefixes.includes(postalCode.slice(0, 2))) {
          return reply(400, { error: `This postal code does not belong to ${city.name}.` });
        }
      }
    } else {
      postalCode = ""; // this country has no postal codes
    }

    const name = clean(body?.name, 60);
    const nameProblem = nameError(name);
    if (nameProblem) return reply(400, { error: nameProblem });

    const phone = parsePhoneNumberFromString(clean(body?.phone, 25), country.iso2);
    if (!phone || phone.country !== country.iso2 || !phone.isValid() ||
        !["MOBILE", "FIXED_LINE_OR_MOBILE"].includes(phone.getType() ?? "")) {
      return reply(400, { error: `Enter a valid mobile number from ${country.name}.` });
    }

    const { count, error: countError } = await db
      .from("addresses").select("id", { count: "exact", head: true }).eq("userId", user.id);
    if (countError) throw countError;

    const { data: address, error: insertError } = await db.from("addresses").insert({
      userId: user.id,
      name,
      phoneNumber: phone.number, // international form, e.g. +923001234567
      street,
      postalCode,
      city: city.name,
      state: state.name,
      country: country.name,
      country_code: country.iso2,
      state_id: state.id,
      city_id: city.id,
      verified: true,
      isSelected: (count ?? 0) === 0,
    }).select().single();
    if (insertError) {
      // Our own database messages (e.g. the 5-address limit) are for customers
      if (insertError.code === "P0001") return reply(409, { error: insertError.message });
      throw insertError;
    }
    return reply(200, { address });
  } catch (e) {
    console.error("Address request failed:", describeError(e));
    return reply(502, { error: "Could not save the address right now. Please try again in a moment." });
  }
});
