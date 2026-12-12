// Address rules shared by the addresses function (and its tests).
// Keep them the same as the app (lib/utils/validators/validation.dart).

/** Long runs of consonants (e.g. "djnjcnsjcdn") are keyboard-mash, not words. */
export function looksLikeGibberish(text: string, maxRun: number): boolean {
  if (/(.)\1{3,}/iu.test(text)) return true; // the same character 4+ times
  const run = new RegExp(`[bcdfghjklmnpqrstvwxz]{${maxRun},}`, "i");
  return text.split(/[\s,./#\-']+/).some((w) => w.length > 25 || run.test(w));
}

const NAME_WORD = /^\p{L}+(['\-]\p{L}+)*\.?$/u;
export function nameError(name: string): string | null {
  if (name.length < 3 || name.length > 60) return "Enter your first and last name.";
  const words = name.split(" ");
  if (!words.every((w) => NAME_WORD.test(w))) return "The name may contain letters only.";
  if (words.filter((w) => w.replace(/['\-.]/g, "").length >= 2).length < 2) return "Enter your first and last name.";
  if (looksLikeGibberish(name, 5)) return "Please enter your real name.";
  return null;
}

export function streetError(street: string): string | null {
  if (street.length < 8 || street.length > 200) return "Enter your full street address (house number and street).";
  if (!/^[\p{L}\p{N} ,.#/\-'()]+$/u.test(street)) return "The street address may contain letters, numbers and , . # / - only.";
  if (!/\p{N}/u.test(street)) return "Add your house or street number to the address.";
  if ((street.match(/\p{L}{2,}/gu) ?? []).length < 2) return "Add the street, block or area name to the address.";
  if (looksLikeGibberish(street, 6)) return "Please enter a real street address.";
  return null;
}
