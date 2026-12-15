import test from "node:test"
import assert from "node:assert/strict"
import { send, intervals } from "../src/host.ts"
test("every native bridge receives equivalent messages", () => {
  const queue = []
  globalThis.window = {
    webkit: {
      messageHandlers: {
        host: { postMessage: (s) => queue.push(JSON.parse(s)) },
      },
    },
  }
  send("interval", 0)
  window.hostMessage = (s) => {
    queue.push(JSON.parse(s))
    return Promise.resolve()
  }
  send("interval", 0)
  assert.deepEqual(queue, [
    { type: "interval", value: 0, id: "" },
    { type: "interval", value: 0, id: "" },
  ])
  assert.deepEqual(intervals, [0, 60, 300, 600, 900, 1800, 3600])
})
import { displayOptions, language, translations, locales, period } from "../src/i18n.ts"
test("all 20 locales contain every non-empty message and render every interval", () => {
  const keys = Object.keys(translations("en")).sort()
  assert.equal(locales.length, 20)
  for (const [tag] of locales) {
    const catalog = translations(tag)
    assert.deepEqual(Object.keys(catalog).sort(), keys)
    for (const value of Object.values(catalog)) assert.ok(value.trim())
    for (const n of intervals) assert.ok(period(tag, n))
    assert.equal(language("system", [tag + "-XX"]), tag)
  }
  assert.equal(language("system", ["xx", "pt-BR"]), "pt")
  assert.equal(language("system", ["zh-Hans-CN"]), "zh")
  assert.equal(language("unknown", []), "en")
  assert.equal(language("ar", ["en"]), "ar")
})

test("macOS lists all desktops and preserves a disconnected monitor selection", () => {
  const t = translations("en")
  const state = {
    system: "macOS",
    display: "external",
    displays: [{ id: "builtin", name: "Laptop" }],
  }
  assert.deepEqual(displayOptions(state, t), [
    ["auto", t.allDisplays],
    ["external", t.disconnected],
    ["builtin", "Laptop"],
  ])
  state.displays.push({ id: "external", name: "Reconnected" })
  assert.deepEqual(displayOptions(state, t), [
    ["auto", t.allDisplays],
    ["builtin", "Laptop"],
    ["external", "Reconnected"],
  ])
  for (const system of ["Windows", "Linux"]) {
    assert.equal(displayOptions({ ...state, system }, t)[0][1], t.auto)
  }
})
