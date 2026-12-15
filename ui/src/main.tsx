import { useEffect, useRef, useState } from "react"
import { createRoot } from "react-dom/client"
import {
  LockKeyhole,
  Check,
  Film,
  FolderPlus,
  ListVideo,
  Monitor,
  Play,
  Pause,
  Plus,
  Power,
  RotateCw,
  SkipBack,
  SkipForward,
  Trash2,
  VolumeX,
  LoaderCircle,
  CircleAlert,
  PanelsTopLeft,
  Rocket,
  Settings2,
  Leaf,
  Shuffle,
  Languages,
  Scaling,
  EyeOff,
  AppWindow,
  X,
} from "lucide-react"
import { Button } from "@/components/ui/button"
import { Switch } from "@/components/ui/switch"
import { Label } from "@/components/ui/label"
import {
  Select,
  SelectContent,
  SelectItem,
  SelectTrigger,
  SelectValue,
} from "@/components/ui/select"
import {
  AlertDialog,
  AlertDialogAction,
  AlertDialogCancel,
  AlertDialogContent,
  AlertDialogDescription,
  AlertDialogFooter,
  AlertDialogHeader,
  AlertDialogTitle,
} from "@/components/ui/alert-dialog"
import { intervals, send, type State, type Video, type Action } from "./host"
import { language, translations, period, locales, type Texts } from "./i18n"
import "./style.css"

function LockState({ state, t }: { state: string; t: Texts }) {
  const error =
    state === "encodeError"
      ? t.fail
      : state === "aerialError"
        ? t.background
        : state === "noSpace"
          ? t.save
          : ""
  const active = state === "lockActive"
  const Icon = active
    ? LockKeyhole
    : state === "lockReady"
      ? Check
      : error
        ? CircleAlert
        : LoaderCircle
  const label = error
    ? t.retry
    : state.endsWith("%")
      ? state
      : t[state as keyof Texts]
  return (
    <span
      className={"lock-info " + (active ? "synced" : error ? "issue" : "")}
      title={error || label}
    >
      <Icon size={11} className={state.endsWith("%") ? "animate-spin" : ""} />
      <span className="truncate">{active ? label : "Aerial · " + label}</span>
    </span>
  )
}

function Frame({
  item,
  hero = false,
  paused = false,
  fit = false,
}: {
  item: Video
  hero?: boolean
  paused?: boolean
  fit?: boolean
}) {
  const video = useRef<HTMLVideoElement>(null)
  const [broken, setBroken] = useState(false)
  useEffect(() => {
    const v = video.current
    if (!v || !hero) return
    function sync() {
      if (paused || document.hidden) v!.pause()
      else v!.play().catch(() => {})
    }
    sync()
    document.addEventListener("visibilitychange", sync)
    return () => document.removeEventListener("visibilitychange", sync)
  }, [paused, item.src, hero])
  if ((!hero || broken) && item.poster)
    return <img draggable={false} alt="" src={item.poster} />
  if (broken) return <Film aria-hidden className="opacity-60" />
  return (
    <video
      ref={video}
      style={{ objectFit: fit ? "contain" : "cover" }}
      poster={item.poster}
      src={item.src}
      muted
      loop={hero}
      playsInline
      preload={hero ? "auto" : "metadata"}
      onLoadedMetadata={(e) => {
        if (!hero || paused) e.currentTarget.currentTime = 0.2
      }}
      onError={() => setBroken(true)}
    />
  )
}

function Choice({
  name,
  label,
  value,
  options,
  change,
}: {
  name: string
  label: string
  value: string
  options: ReadonlyArray<readonly [string, string]>
  change: (v: string) => void
}) {
  return (
    <Select
      dir={document.dir === "rtl" ? "rtl" : "ltr"}
      value={value}
      onValueChange={change}
    >
      <SelectTrigger size="sm" id={name} aria-label={label}>
        <SelectValue />
      </SelectTrigger>
      <SelectContent position="popper" align="end" collisionPadding={12}>
        {options.map(([v, title]) => (
          <SelectItem key={v} value={v}>
            <bdi>{title}</bdi>
          </SelectItem>
        ))}
      </SelectContent>
    </Select>
  )
}
function Toggle({
  name,
  label,
  checked,
  icon,
}: {
  name: Action
  label: string
  checked: boolean
  icon: React.ReactNode
}) {
  return (
    <div className="setting">
      {icon}
      <Label htmlFor={name}>{label}</Label>
      <Switch
        dir="ltr"
        id={name}
        checked={checked}
        onCheckedChange={(v) => send(name, +v)}
      />
    </div>
  )
}
function LockSettings({ state, t }: { state: State; t: Texts }) {
  if (state.aerial !== undefined) {
    return (
      <Toggle
        name="aerial"
        label={t.syncLock + " · Aerial"}
        checked={state.aerial}
        icon={<LockKeyhole />}
      />
    )
  }
  if (state.syncLock === undefined) return null
  const plugin =
    state.lockBackend === "GNOME"
      ? "Live Lock Screen"
      : state.lockBackend === "KDE"
        ? "Smart Video Wallpaper Reborn"
        : ""
  return (
    <>
      <Toggle
        name="syncLock"
        label={plugin ? t.syncLock : t.lockFrame}
        checked={state.syncLock}
        icon={<LockKeyhole />}
      />
      <p className="lock-help">
        {plugin && <bdi>{plugin} · </bdi>}
        {t.lockNotice}
      </p>
      {state.lockError && (
        <p role="alert" className="lock-help text-red-300">
          {t.lockFailed}
        </p>
      )}
    </>
  )
}
function App() {
  const [s, set] = useState<State>()
  const [settings, configure] = useState(false)
  const [del, confirm] = useState<Video>()
  useEffect(() => {
    window.wallpaperState = (state) => {
      const code = language(state.language, navigator.languages)
      document.documentElement.lang = code
      document.dir = code === "ar" ? "rtl" : "ltr"
      set(state)
    }
    send("ready")
  }, [])
  if (!s)
    return (
      <div className="grid h-screen place-items-center">
        <LoaderCircle className="animate-spin" />
      </div>
    )
  const active = s.items[s.index],
    count = s.items.length
  const code = language(s.language, navigator.languages),
    t = translations(code)
  const stopped = s.paused || !!s.blocked
  const status = s.error
    ? t.preview
    : s.paused
      ? t.paused
      : s.blocked
        ? t[s.blocked]
        : t.desktop
  const err =
    s.error &&
    (Object.hasOwn(t, s.error) ? t[s.error as keyof typeof t] : s.error)
  return (
    <main>
      <header>
        <span className="logo">
          <Play fill="currentColor" size={16} />
        </span>
        <h1>{t.title}</h1>
        <div className="grow" />
        <Button
          variant="ghost"
          size="icon"
          aria-label={t.quit}
          title={t.quit}
          onClick={() => send("quit")}
        >
          <Power />
        </Button>
        <Button
          variant="ghost"
          size="icon"
          aria-label={t.settings}
          title={t.settings}
          onClick={() => configure(true)}
        >
          <Settings2 />
        </Button>
        <Button onClick={() => send("import")} disabled={s.busy}>
          {s.busy ? <LoaderCircle className="animate-spin" /> : <Plus />}
          {s.busy ? t.adding : t.add}
        </Button>
      </header>
      {s.lockError && !settings && (
        <div className="error" role="alert">
          <LockKeyhole size={15} />
          {t.lockFailed}
        </div>
      )}
      {err && (
        <div className="error" role="alert">
          <CircleAlert size={15} />
          {err}
        </div>
      )}
      <div className="split">
        <div className="left">
          {active ? (
            <section className="preview">
              <Frame
                key={active.id}
                item={active}
                hero
                paused={stopped}
                fit={s.fit}
              />
              <div className="shade" />
              <span className="status">
                <i className={stopped || s.error ? "stopped" : ""} />
                {status}
              </span>
              <VolumeX size={17} className="mute" aria-label={t.muted} />
              <div className="transport">
                <strong title={active.title}>{active.title}</strong>
                <Button
                  variant="ghost"
                  size="icon-sm"
                  disabled={count < 2}
                  aria-label={t.back}
                  onClick={() => send("previous")}
                >
                  <SkipBack fill="currentColor" />
                </Button>
                <Button
                  size="icon"
                  className="rounded-full bg-white text-black hover:bg-white/90"
                  disabled={!!s.blocked}
                  aria-label={s.paused ? t.play : t.pause}
                  onClick={() => send("pause")}
                >
                  {stopped ? (
                    <Play fill="currentColor" />
                  ) : (
                    <Pause fill="currentColor" />
                  )}
                </Button>
                <Button
                  variant="ghost"
                  size="icon-sm"
                  disabled={count < 2}
                  aria-label={t.next}
                  onClick={() => send("next")}
                >
                  <SkipForward fill="currentColor" />
                </Button>
              </div>
            </section>
          ) : (
            <section className="preview empty">
              <span>
                <FolderPlus size={27} />
              </span>
              <strong>{t.empty}</strong>

              <Button
                variant="outline"
                disabled={s.busy}
                onClick={() => send("import")}
              >
                {t.pick}
              </Button>
            </section>
          )}
          <section className="settings">
            <div className="setting">
              <RotateCw />
              <Label htmlFor="period">{t.rotation}</Label>
              <Choice
                name="period"
                label={t.rotation}
                value={String(s.seconds)}
                options={intervals.map((n) => [String(n), period(code, n)])}
                change={(v) => send("interval", Number(v))}
              />
            </div>
            <div className="setting">
              <Leaf className={s.energy ? "eco" : ""} />
              <Label htmlFor="energy">{t.power}</Label>
              <Choice
                name="energy"
                label={t.power}
                value={String(s.energy)}
                options={[
                  ["0", t.off],
                  ["1", t.low],
                  ["2", t.battery],
                ]}
                change={(v) => send("energy", Number(v))}
              />
            </div>
            <Toggle
              name="shuffle"
              icon={<Shuffle />}
              label={t.shuffle}
              checked={s.shuffle}
            />
          </section>
        </div>
        <aside>
          <h2>
            <ListVideo size={18} />
            {t.list} <span>{count}</span>
          </h2>
          <div className="list">
            {s.items.map((item, i) => (
              <div
                key={item.id}
                className={"row " + (i === s.index ? "active" : "")}
              >
                <button
                  type="button"
                  className="pick"
                  onClick={() => {
                    if (
                      item.lock &&
                      ["encodeError", "aerialError", "noSpace"].includes(
                        item.lock,
                      )
                    )
                      send("retry", 0, item.id)
                    send("select", i, item.id)
                  }}
                  aria-pressed={i === s.index}
                  title={item.title}
                >
                  <span className="thumb">
                    <Frame item={item} />
                  </span>
                  <span className="clip-label">
                    <span className="name">{item.title}</span>
                    {item.lock && <LockState state={item.lock} t={t} />}
                  </span>
                  {i === s.index && (
                    <span className={"bars " + (stopped ? "hold" : "")}>
                      <b />
                      <b />
                      <b />
                    </span>
                  )}
                </button>
                <Button
                  size="icon-xs"
                  variant="ghost"
                  className="remove"
                  onClick={() => confirm(item)}
                  aria-label={t.remove + " " + item.title}
                  title={t.remove}
                >
                  <Trash2 />
                </Button>
              </div>
            ))}
            {!count && (
              <div className="none">
                <Film size={23} />
                {t.empty}
              </div>
            )}
          </div>
          <footer>
            <Monitor size={14} />
            {s.system}
            <Button
              variant="ghost"
              size="sm"
              className="ms-auto"
              onClick={() => configure(true)}
            >
              <Languages />
              {t.name}
            </Button>
          </footer>
        </aside>
      </div>
      <AlertDialog open={settings} onOpenChange={configure}>
        <AlertDialogContent className="prefs" aria-describedby={undefined}>
          <AlertDialogHeader>
            <AlertDialogTitle>{t.settings}</AlertDialogTitle>
          </AlertDialogHeader>
          <section className="settings">
            <div className="setting">
              <Languages />
              <Label htmlFor="language">{t.lang}</Label>
              <Choice
                name="language"
                label={t.lang}
                value={s.language || "system"}
                options={[["system", t.system], ...locales]}
                change={(v) => send("language", 0, v)}
              />
            </div>
            {s.displays && (
              <div className="setting">
                <Monitor />
                <Label htmlFor="display">{t.monitor}</Label>
                <Choice
                  name="display"
                  label={t.monitor}
                  value={s.display || "auto"}
                  options={[
                    ["auto", t.auto],
                    ...s.displays.map((d) => [d.id, d.name] as const),
                  ]}
                  change={(v) => send("display", 0, v)}
                />
              </div>
            )}
            <div className="setting">
              <Scaling />
              <Label htmlFor="fit">{t.fit}</Label>
              <Choice
                name="fit"
                label={t.fit}
                value={s.fit ? "1" : "0"}
                options={[
                  ["0", t.fill],
                  ["1", t.contain],
                ]}
                change={(v) => send("fit", Number(v))}
              />
            </div>
            {s.hide !== undefined && (
              <Toggle
                name="hide"
                label={t.hidden}
                checked={s.hide}
                icon={<EyeOff />}
              />
            )}
            <LockSettings state={s} t={t} />
            {s.still !== undefined && !s.aerial && (
              <Toggle
                name="still"
                label={t.still}
                checked={s.still}
                icon={<PanelsTopLeft />}
              />
            )}
            {s.login !== undefined && (
              <Toggle
                name="login"
                label={t.login}
                checked={s.login}
                icon={<Rocket />}
              />
            )}
            {s.apps && (
              <>
                <div className="setting">
                  <AppWindow />
                  <Label htmlFor="rule">{t.apps}</Label>
                  <Button
                    id="rule"
                    size="icon-sm"
                    variant="outline"
                    aria-label={t.apps}
                    onClick={() => send("addApp")}
                  >
                    <Plus />
                  </Button>
                </div>
                {s.apps.map((app) => (
                  <div key={app.id} className="setting rule">
                    <span className="grow truncate">{app.name}</span>
                    <Button
                      variant="ghost"
                      aria-label={t.remove + " " + app.name}
                      onClick={() => send("removeApp", 0, app.id)}
                    >
                      <X />
                    </Button>
                  </div>
                ))}
              </>
            )}
          </section>
          <AlertDialogFooter>
            <AlertDialogAction>{t.done}</AlertDialogAction>
          </AlertDialogFooter>
        </AlertDialogContent>
      </AlertDialog>
      <AlertDialog open={!!del} onOpenChange={(v) => !v && confirm(undefined)}>
        <AlertDialogContent className="max-w-[380px]">
          <AlertDialogHeader>
            <AlertDialogTitle>{t.confirm}</AlertDialogTitle>
            <AlertDialogDescription className="break-words">
              <bdi>{del?.title}</bdi> · {t.kept}
            </AlertDialogDescription>
          </AlertDialogHeader>
          <AlertDialogFooter>
            <AlertDialogCancel>{t.cancel}</AlertDialogCancel>
            <AlertDialogAction
              variant="destructive"
              onClick={() => del && send("remove", 0, del.id)}
            >
              {t.remove}
            </AlertDialogAction>
          </AlertDialogFooter>
        </AlertDialogContent>
      </AlertDialog>
    </main>
  )
}
for (const evt of ["dragover", "drop", "contextmenu"])
  window.addEventListener(evt, (e) => e.preventDefault())
createRoot(document.getElementById("root")!).render(<App />)
