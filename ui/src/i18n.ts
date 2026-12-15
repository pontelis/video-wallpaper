import catalog from "./locales.json" with { type: "json" }
export type Language = keyof typeof catalog
export type Texts = typeof catalog.en
export const locales = Object.entries(catalog).map(
  ([key, strings]) => [key, strings.name] as const,
)
export function language(id: string, preferred: readonly string[]): Language {
  const choices = id === "system" || !id ? preferred : [id]
  for (const value of choices) {
    const code = value.toLowerCase().split(/[-_]/)[0]
    if (Object.hasOwn(catalog, code)) return code as Language
  }
  return "en"
}
export function translations(code: Language) {
  return catalog[code]
}
export function period(code: Language, seconds: number) {
  if (!seconds) return catalog[code].off
  return new Intl.NumberFormat(code, {
    style: "unit",
    unit: seconds === 3600 ? "hour" : "minute",
    unitDisplay: "short",
  }).format(seconds === 3600 ? 1 : seconds / 60)
}
