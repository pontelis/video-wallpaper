import type { State } from "./host"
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

export function displayOptions(
  { system, display, displays = [] }: Pick<State, "system" | "display" | "displays">,
  t: Texts,
) {
  const mac = system === "macOS"
  const options: [string, string][] = [["auto", mac ? t.allDisplays : t.auto]]
  if (mac && display && display !== "auto" && !displays.some((d) => d.id === display)) {
    options.push([display, t.disconnected])
  }
  for (const { id, name } of displays) options.push([id, name])
  return options
}
