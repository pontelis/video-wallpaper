import assert from "node:assert/strict"
import { readFileSync } from "node:fs"
import test from "node:test"
import { locales } from "../src/i18n.ts"

const root = new URL("../../", import.meta.url)
const read = (name) => readFileSync(new URL(name, root), "utf8")

test("each UI language has a linked guide with valid local references", () => {
  const index = read("README.md")
  const guides = ["AGENTS.md", "CONTRIBUTING.md"]
  for (const [code] of locales) {
    const name = code === "en" ? "README.md" : `README.${code}.md`
    if (code !== "en") {
      assert.ok(index.includes(`](${name})`), `Missing index entry for ${name}`)
      assert.ok(read(name).includes("](README.md#languages)"), name)
    }
    guides.push(name)
  }

  for (const name of guides) {
    for (const [, link] of read(name).matchAll(/\]\(([^)]+)\)/g)) {
      if (link.startsWith("https://")) continue
      const [file, anchor] = link.split("#")
      const content = read(file || name)
      if (anchor) {
        const headings = [...content.matchAll(/^#+ (.+)$/gm)]
        assert.ok(
          headings.some(([, title]) => title.toLowerCase().replaceAll(" ", "-") === anchor),
          `${name} links to missing heading ${link}`,
        )
      }
    }
  }
})
