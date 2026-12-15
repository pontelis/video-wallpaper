export type Video = {
  id: string
  title: string
  src: string
  poster?: string
  lock?: string
}
export type State = {
  items: Video[]
  index: number
  seconds: number
  paused: boolean
  system: string
  language: string
  energy: number
  shuffle: boolean
  fit: boolean
  hide?: boolean
  blocked?: "saving" | "covered" | "appPause" | ""
  display?: string
  displays?: { id: string; name: string }[]
  apps?: { id: string; name: string }[]
  login?: boolean
  syncLock?: boolean
  lockError?: boolean
  lockBackend?: "GNOME" | "KDE"
  aerial?: boolean
  still?: boolean
  error?: string
  busy?: boolean
}
export const intervals = [0, 60, 300, 600, 900, 1800, 3600] as const
export type Action =
  | "language"
  | "energy"
  | "shuffle"
  | "fit"
  | "display"
  | "hide"
  | "addApp"
  | "removeApp"
  | "ready"
  | "import"
  | "pause"
  | "select"
  | "remove"
  | "interval"
  | "login"
  | "aerial"
  | "syncLock"
  | "retry"
  | "still"
  | "quit"
  | "next"
  | "previous"
declare global {
  interface Window {
    wallpaperState: (s: State) => void
    hostMessage?: (s: string) => Promise<void>
    webkit?: {
      messageHandlers?: { host?: { postMessage: (s: string) => void } }
    }
  }
}
export function send(type: Action, value = 0, id = "") {
  const msg = JSON.stringify({ type, value, id })
  if (window.hostMessage) void window.hostMessage(msg)
  else window.webkit?.messageHandlers?.host?.postMessage(msg)
}
