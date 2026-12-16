"use client";

import React, { useEffect, useId, useRef, useState } from "react";
import {
  AnimatePresence,
  motion,
  useInView,
  useScroll,
  useTransform,
} from "framer-motion";
import { AGRI_EASE, AGRI_SPRING } from "@/lib/motion";
import {
  AlarmClock,
  ArrowLeft,
  Bell,
  CheckCircle2,
  ChevronDown,
  ChevronUp,
  Clock,
  Droplets,
  Gauge,
  LayoutGrid,
  Leaf,
  Link2,
  Link2Off,
  Minus,
  Plus,
  Power,
  Router,
  Settings,
  Square,
  Timer,
  Trash2,
} from "lucide-react";

type ShowcaseGuideTab = "beranda" | "baris" | "pengaturan";
type ReplicaView = "beranda" | "pengaturan" | "notifikasi";
type DurationOption = 0 | 15 | 30 | 45;

interface ZoneAlarm {
  id: string;
  time: string;
  level: 1 | 2 | 3;
}

interface PlantZone {
  id: number;
  name: string;
  location: string;
  isWatering: boolean;
  alarms: ZoneAlarm[];
}

interface AppNotification {
  id: string;
  title: string;
  detail: string;
  time: string;
}

const GUIDE_TABS: { id: ShowcaseGuideTab; title: string; summary: string }[] = [
  {
    id: "beranda",
    title: "Beranda & siram semua",
    summary:
      "Satu tombol bulat besar untuk menyalakan air ke seluruh kebun, lengkap dengan pilihan waktu agar berhenti otomatis.",
  },
  {
    id: "baris",
    title: "Atur 3 jalur tanaman",
    summary:
      "Buka tiap baris tanaman untuk melihat dan mengubah jadwal siram harian beserta tingkat durasinya.",
  },
  {
    id: "pengaturan",
    title: "Pengaturan & kunci alat",
    summary:
      "Lihat status alat yang tersambung ke satu ponsel pemilik serta atur lama siram Level 1, 2, dan 3.",
  },
];

const INITIAL_ZONES: PlantZone[] = [
  {
    id: 1,
    name: "Baris 1",
    location: "Bedengan Depan",
    isWatering: false,
    alarms: [
      { id: "a1", time: "06:00 WIB", level: 1 },
      { id: "a2", time: "16:30 WIB", level: 2 },
    ],
  },
  {
    id: 2,
    name: "Baris 2",
    location: "Rak Bibit & Semai",
    isWatering: false,
    alarms: [{ id: "b1", time: "06:30 WIB", level: 2 }],
  },
  {
    id: 3,
    name: "Baris 3",
    location: "Hortikultura & Buah",
    isWatering: false,
    alarms: [{ id: "c1", time: "07:00 WIB", level: 3 }],
  },
];

const DURATION_OPTIONS: { label: string; value: DurationOption }[] = [
  { label: "Tanpa batas", value: 0 },
  { label: "15 detik", value: 15 },
  { label: "30 detik", value: 30 },
  { label: "45 detik", value: 45 },
];

export function AppScreensShowcase() {
  const baseId = useId();
  const sectionRef = useRef<HTMLElement>(null);
  const showcaseInView = useInView(sectionRef, { once: false, amount: 0.08 });
  const bodyScrollRef = useRef<HTMLDivElement>(null);
  const zonesAnchorRef = useRef<HTMLDivElement>(null);
  const snackTimerRef = useRef<number | null>(null);

  const { scrollYProgress } = useScroll({
    target: sectionRef,
    offset: ["start end", "end start"],
  });
  const stageY = useTransform(scrollYProgress, [0, 1], [34, -26]);

  const [guideTab, setGuideTab] = useState<ShowcaseGuideTab>("beranda");
  const [view, setView] = useState<ReplicaView>("beranda");
  const [isConnected, setIsConnected] = useState(true);
  const [hasInteracted, setHasInteracted] = useState(false);

  const [pumpOn, setPumpOn] = useState(false);
  const [timerSec, setTimerSec] = useState<DurationOption>(30);
  const [remainingSec, setRemainingSec] = useState<number>(30);

  const [zones, setZones] = useState<PlantZone[]>(INITIAL_ZONES);
  const [expandedIds, setExpandedIds] = useState<number[]>([1]);
  const [levelDurations, setLevelDurations] = useState<Record<1 | 2 | 3, number>>({
    1: 15,
    2: 30,
    3: 45,
  });

  const [notifications, setNotifications] = useState<AppNotification[]>([
    {
      id: "n0",
      title: "Alat Kebun Tersambung",
      detail: "Kotak Kebun Utama (FP-Desa-01) siap menerima perintah.",
      time: "Baru saja",
    },
  ]);
  const [unreadCount, setUnreadCount] = useState(1);
  const [snackMsg, setSnackMsg] = useState<string | null>(null);

  const pushFeedback = (snack: string, title: string, detail: string) => {
    setSnackMsg(snack);
    if (snackTimerRef.current !== null) {
      window.clearTimeout(snackTimerRef.current);
    }
    snackTimerRef.current = window.setTimeout(() => {
      setSnackMsg(null);
    }, 2500);

    setNotifications((prev) => [
      {
        id: `${Date.now()}`,
        title,
        detail,
        time: "Baru saja",
      },
      ...prev.slice(0, 9),
    ]);
    setUnreadCount((c) => c + 1);
  };

  useEffect(() => {
    return () => {
      if (snackTimerRef.current !== null) {
        window.clearTimeout(snackTimerRef.current);
      }
    };
  }, []);

  useEffect(() => {
    if (!pumpOn || timerSec === 0) return;
    const id = window.setInterval(() => {
      setRemainingSec((prev) => {
        if (prev <= 1) {
          setPumpOn(false);
          pushFeedback(
            "Timer selesai. Kran utama otomatis ditutup.",
            "Timer Siram Selesai",
            `Kran utama otomatis ditutup setelah ${timerSec} detik.`
          );
          return timerSec;
        }
        return prev - 1;
      });
    }, 1000);
    return () => window.clearInterval(id);
  }, [pumpOn, timerSec]);

  const handleGuideTabSelect = (tab: ShowcaseGuideTab) => {
    setGuideTab(tab);
    if (tab === "pengaturan") {
      setView("pengaturan");
      return;
    }
    setView("beranda");
    window.setTimeout(() => {
      if (tab === "beranda") {
        bodyScrollRef.current?.scrollTo({ top: 0, behavior: "smooth" });
      } else {
        setExpandedIds((prev) => (prev.includes(1) ? prev : [1, ...prev]));
        const container = bodyScrollRef.current;
        const target = zonesAnchorRef.current;
        if (container && target) {
          container.scrollTo({
            top: target.offsetTop - 12,
            behavior: "smooth",
          });
        }
      }
    }, 80);
  };

  const handleTabKeyDown = (
    e: React.KeyboardEvent<HTMLButtonElement>,
    idx: number
  ) => {
    if (e.key === "ArrowRight" || e.key === "ArrowDown") {
      e.preventDefault();
      const next = (idx + 1) % GUIDE_TABS.length;
      handleGuideTabSelect(GUIDE_TABS[next].id);
      document.getElementById(`${baseId}-tab-${GUIDE_TABS[next].id}`)?.focus();
    } else if (e.key === "ArrowLeft" || e.key === "ArrowUp") {
      e.preventDefault();
      const prev = (idx - 1 + GUIDE_TABS.length) % GUIDE_TABS.length;
      handleGuideTabSelect(GUIDE_TABS[prev].id);
      document.getElementById(`${baseId}-tab-${GUIDE_TABS[prev].id}`)?.focus();
    }
  };

  const togglePump = () => {
    if (!isConnected) {
      pushFeedback(
        "Hubungkan alat terlebih dahulu di Pengaturan.",
        "Alat Belum Tersambung",
        "Buka Pengaturan untuk menyambungkan kembali kotak kebun."
      );
      setView("pengaturan");
      setGuideTab("pengaturan");
      return;
    }
    const next = !pumpOn;
    setPumpOn(next);
    if (next) {
      setRemainingSec(timerSec);
      pushFeedback(
        timerSec > 0
          ? `Kran dibuka. Menyiram semua tanaman (${timerSec} detik).`
          : "Kran dibuka. Menyiram semua tanaman.",
        "Siram Semua Dimulai",
        timerSec > 0
          ? `Pompa menyala selama ${timerSec} detik.`
          : "Pompa menyala tanpa batas waktu."
      );
    } else {
      setRemainingSec(timerSec);
      pushFeedback(
        "Kran ditutup. Penyiraman selesai.",
        "Siram Semua Dihentikan",
        "Pompa dan seluruh kran kebun ditutup."
      );
    }
  };

  const handleSelectTimer = (sec: DurationOption) => {
    setTimerSec(sec);
    setRemainingSec(sec);
    if (pumpOn && sec > 0) {
      setRemainingSec(sec);
    }
  };

  const toggleExpandZone = (id: number) => {
    setExpandedIds((prev) =>
      prev.includes(id) ? prev.filter((item) => item !== id) : [...prev, id]
    );
  };

  const toggleZoneWater = (zoneId: number) => {
    if (!isConnected) {
      pushFeedback(
        "Hubungkan alat terlebih dahulu di Pengaturan.",
        "Alat Belum Tersambung",
        "Buka Pengaturan untuk menyambungkan kotak kebun."
      );
      return;
    }
    setZones((prev) =>
      prev.map((z) => {
        if (z.id !== zoneId) return z;
        const nextOn = !z.isWatering;
        pushFeedback(
          nextOn
            ? `${z.name} dinyalakan. Air mulai mengalir.`
            : `${z.name} dimatikan. Penyiraman selesai.`,
          nextOn ? `${z.name} dinyalakan` : `${z.name} dimatikan`,
          nextOn
            ? `Penyiraman manual ${z.name} (${z.location}) dimulai.`
            : `Penyiraman manual ${z.name} dihentikan.`
        );
        return { ...z, isWatering: nextOn };
      })
    );
  };

  const addZoneAlarm = (zoneId: number) => {
    const times = ["07:30 WIB", "15:30 WIB", "17:00 WIB", "17:30 WIB"];
    setZones((prev) =>
      prev.map((z) => {
        if (z.id !== zoneId) return z;
        const nextTime = times[z.alarms.length % times.length];
        const newAlarm: ZoneAlarm = {
          id: `${zoneId}-${Date.now()}`,
          time: nextTime,
          level: 1,
        };
        pushFeedback(
          `Jadwal ${nextTime} ditambahkan ke ${z.name}.`,
          `Jadwal Baru (${z.name})`,
          `Jadwal otomatis pukul ${nextTime} ditambahkan.`
        );
        return { ...z, alarms: [...z.alarms, newAlarm] };
      })
    );
  };

  const removeZoneAlarm = (zoneId: number, alarmId: string) => {
    setZones((prev) =>
      prev.map((z) =>
        z.id === zoneId
          ? { ...z, alarms: z.alarms.filter((a) => a.id !== alarmId) }
          : z
      )
    );
    pushFeedback(
      "Jadwal siram dihapus.",
      "Jadwal Dihapus",
      "Satu jadwal alarm harian telah dihapus."
    );
  };

  const stepAlarmLevel = (zoneId: number, alarmId: string, delta: -1 | 1) => {
    setZones((prev) =>
      prev.map((z) => {
        if (z.id !== zoneId) return z;
        return {
          ...z,
          alarms: z.alarms.map((a) => {
            if (a.id !== alarmId) return a;
            const nextLevel = Math.min(3, Math.max(1, a.level + delta)) as
              | 1
              | 2
              | 3;
            return { ...a, level: nextLevel };
          }),
        };
      })
    );
  };

  const stepLevelDuration = (level: 1 | 2 | 3, delta: -5 | 5) => {
    setLevelDurations((prev) => {
      const next = Math.min(120, Math.max(5, prev[level] + delta));
      return { ...prev, [level]: next };
    });
  };

  const toggleConnection = () => {
    if (isConnected) {
      setIsConnected(false);
      setPumpOn(false);
      setZones((prev) => prev.map((z) => ({ ...z, isWatering: false })));
      pushFeedback(
        "Sambungan ke kotak kebun dilepaskan.",
        "Alat Terputus",
        "Kunci pemilik pada FP-Desa-01 telah dilepaskan."
      );
    } else {
      setIsConnected(true);
      pushFeedback(
        "Berhasil tersambung ke Kotak Kebun Utama.",
        "Alat Tersambung",
        "Ponsel ini kembali menjadi pemilik aktif FP-Desa-01."
      );
    }
  };

  const openNotifications = () => {
    setUnreadCount(0);
    setView((prev) => (prev === "notifikasi" ? "beranda" : "notifikasi"));
  };

  const statusText = !isConnected
    ? "Belum tersambung"
    : pumpOn
      ? "Sedang menyiram"
      : "Sistem normal";
  const anyWatering = pumpOn || zones.some((z) => z.isWatering);
  const timerRatio =
    timerSec === 0 ? 1 : Math.max(0, Math.min(1, remainingSec / timerSec));

  return (
    <section ref={sectionRef} id="tampilan" className="switcher-section">
      <div className="container studio-grid">
        <div className="studio-sidebar">
          <motion.div
            initial={{ opacity: 0, y: 24 }}
            animate={
              showcaseInView ? { opacity: 1, y: 0 } : { opacity: 0, y: 24 }
            }
            transition={{ duration: 0.55, ease: AGRI_EASE }}
            className="studio-head"
          >
            <h2>Coba wujud asli aplikasi FloraPulse.</h2>
            <p className="lead">
              Seluruh tombol di samping bisa langsung dipencet, persis seperti
              saat dipakai di HP.
            </p>
          </motion.div>

          <div
            role="tablist"
            aria-label="Pilih bagian aplikasi yang ingin dilihat"
            className="studio-tablist"
          >
            {GUIDE_TABS.map((item, idx) => {
              const selected = guideTab === item.id;
              return (
                <motion.button
                  key={item.id}
                  id={`${baseId}-tab-${item.id}`}
                  type="button"
                  role="tab"
                  aria-selected={selected}
                  aria-controls={`${baseId}-panel`}
                  tabIndex={selected ? 0 : -1}
                  initial={{ opacity: 0, x: -24 }}
                  animate={
                    showcaseInView
                      ? { opacity: 1, x: 0 }
                      : { opacity: 0, x: -24 }
                  }
                  whileHover={{ x: 4 }}
                  transition={{
                    opacity: { duration: 0.45, delay: idx * 0.08, ease: AGRI_EASE },
                    x: AGRI_SPRING,
                  }}
                  onClick={() => handleGuideTabSelect(item.id)}
                  onKeyDown={(e) => handleTabKeyDown(e, idx)}
                  className="studio-tab"
                >
                  {selected && (
                    <motion.span
                      layoutId="florapulse-screen-bar"
                      aria-hidden="true"
                      className="studio-tab__bar"
                      transition={AGRI_SPRING}
                    />
                  )}
                  <span className="studio-tab__head">
                    <span className="studio-tab__num num">0{idx + 1}</span>
                    <span className="studio-tab__title">{item.title}</span>
                  </span>
                  <span className="studio-tab__summary">{item.summary}</span>
                </motion.button>
              );
            })}
          </div>
        </div>

        <motion.div style={{ y: stageY }} className="studio-stage">
          <motion.div
            aria-hidden="true"
            animate={{
              scale: anyWatering ? 1.08 : 0.94,
              opacity: anyWatering ? 1 : 0.45,
            }}
            transition={{ duration: 0.45, ease: AGRI_EASE }}
            className="replica-stage-glow"
          />
          <motion.div
            id={`${baseId}-panel`}
            role="tabpanel"
            aria-labelledby={`${baseId}-tab-${guideTab}`}
            onPointerDown={() => setHasInteracted(true)}
            initial={{ opacity: 0, y: 38, scale: 0.95 }}
            animate={
              showcaseInView
                ? { opacity: 1, y: 0, scale: 1 }
                : { opacity: 0, y: 38, scale: 0.95 }
            }
            transition={{ duration: 0.6, ease: AGRI_EASE }}
            className="replica-shell"
          >
            {/* App Top Header (_Header) */}
            <div className="replica-header">
              <div className="replica-brand">
                <img
                  src="/images/logo.png"
                  alt=""
                  width={26}
                  height={26}
                />
                <span>FloraPulse</span>
              </div>

              <button
                type="button"
                aria-label="Buka riwayat notifikasi"
                onClick={openNotifications}
                className="replica-bell-btn"
              >
                <motion.span
                  key={unreadCount}
                  initial={unreadCount > 0 ? { rotate: -14, scale: 1.12 } : { rotate: 0 }}
                  animate={{ rotate: 0, scale: 1 }}
                  transition={AGRI_SPRING}
                  className="replica-bell-icon-wrap"
                >
                  <Bell size={18} aria-hidden="true" />
                </motion.span>
                {unreadCount > 0 && (
                  <span className="replica-bell-badge num">
                    {unreadCount > 9 ? "9+" : unreadCount}
                  </span>
                )}
              </button>
            </div>

            {/* App Scrollable Body */}
            <div ref={bodyScrollRef} className="replica-body">
              <AnimatePresence mode="wait" initial={false}>
                {view === "beranda" && (
                  <motion.div
                    key="beranda"
                    initial={{ opacity: 0, x: 14 }}
                    animate={{ opacity: 1, x: 0 }}
                    exit={{ opacity: 0, x: -10 }}
                    transition={{ duration: 0.22, ease: AGRI_EASE }}
                    className="replica-stack"
                  >
                  {/* _Greeting */}
                  <div className="replica-greeting">
                    <div className="replica-greeting__top">
                      <h3>Beranda</h3>
                      <span
                        className={
                          isConnected
                            ? "replica-status-pill"
                            : "replica-status-pill replica-status-pill--danger"
                        }
                      >
                        <span
                          aria-hidden="true"
                          className={
                            isConnected
                              ? "replica-live-dot replica-live-dot--on"
                              : "replica-live-dot"
                          }
                        />
                        <span>{statusText}</span>
                      </span>
                    </div>
                    <p className="replica-sub num">
                      {isConnected
                        ? "FP-Desa-01, Sinyal WiFi kuat (-58 dBm)"
                        : "Belum ada alat terhubung, buka menu Pengaturan"}
                    </p>
                  </div>

                  {/* _ManualWatering Card */}
                  <div className="replica-card replica-manual">
                    <div className="replica-card-head">
                      <span className="replica-icon-mint" aria-hidden="true">
                        <Droplets size={16} />
                      </span>
                      <span className="replica-card-title">
                        Siram Semua Tanaman
                      </span>
                    </div>

                    <div className="replica-power-outer">
                      {pumpOn && (
                        <>
                          <span
                            aria-hidden="true"
                            className="replica-pulse-ring"
                          />
                          <span
                            aria-hidden="true"
                            className="replica-pulse-ring replica-pulse-ring--delay"
                          />
                          <svg
                            viewBox="0 0 124 124"
                            width={124}
                            height={124}
                            aria-hidden="true"
                            className="replica-power-ring-svg"
                          >
                            <circle
                              cx="62"
                              cy="62"
                              r="54"
                              className="replica-power-ring-track"
                            />
                            <motion.circle
                              cx="62"
                              cy="62"
                              r="54"
                              initial={{ pathLength: 0 }}
                              animate={{ pathLength: timerRatio }}
                              transition={{ duration: 0.45, ease: AGRI_EASE }}
                              className="replica-power-ring-fill"
                            />
                          </svg>
                          <span
                            aria-hidden="true"
                            className="replica-droplet-spark replica-droplet-spark--1"
                          />
                          <span
                            aria-hidden="true"
                            className="replica-droplet-spark replica-droplet-spark--2"
                          />
                          <span
                            aria-hidden="true"
                            className="replica-droplet-spark replica-droplet-spark--3"
                          />
                        </>
                      )}
                      <motion.button
                        type="button"
                        whileHover={{ scale: 1.06 }}
                        whileTap={{ scale: 0.94 }}
                        aria-pressed={pumpOn}
                        aria-label={
                          pumpOn
                            ? "Matikan kran penyiraman"
                            : "Nyalakan kran penyiraman"
                        }
                        onClick={togglePump}
                        className="replica-power-btn"
                      >
                        <motion.span
                          aria-hidden="true"
                          animate={pumpOn ? { scale: [1, 1.1, 1] } : { scale: 1 }}
                          transition={{ duration: 0.5, ease: AGRI_EASE }}
                          className="replica-power-icon-wrap"
                        >
                          <Power size={30} />
                        </motion.span>
                      </motion.button>
                    </div>

                    <div className="replica-power-copy">
                      <p
                        className={
                          pumpOn
                            ? "replica-power-status replica-power-status--on"
                            : "replica-power-status"
                        }
                      >
                        {pumpOn ? "Kran Terbuka" : "Kran Tertutup"}
                      </p>
                      <p className="replica-sub num">
                        {pumpOn
                          ? timerSec === 0
                            ? "Menyiram terus, ketuk tombol daya untuk menutup"
                            : `Sisa waktu ${remainingSec} detik, ketuk untuk menutup`
                          : "Ketuk tombol daya untuk menyiram semua tanaman"}
                      </p>
                    </div>

                    <div className="replica-timer-box">
                      <div className="replica-timer-label">
                        <Timer size={14} aria-hidden="true" />
                        <span>Timer siram</span>
                      </div>
                      <div
                        role="group"
                        aria-label="Pilihan timer siram utama"
                        className="replica-chip-wrap"
                      >
                        {DURATION_OPTIONS.map((opt) => {
                          const selected = timerSec === opt.value;
                          return (
                            <button
                              key={opt.value}
                              type="button"
                              aria-pressed={selected}
                              onClick={() => handleSelectTimer(opt.value)}
                              className="replica-chip num"
                            >
                              {selected ? (
                                <motion.span
                                  layoutId="replica-timer-active"
                                  aria-hidden="true"
                                  className="replica-chip__bg"
                                  transition={AGRI_SPRING}
                                />
                              ) : null}
                              <span className="replica-chip__label">
                                {opt.label}
                              </span>
                            </button>
                          );
                        })}
                      </div>
                    </div>

                    {pumpOn && (
                      <div aria-hidden="true" className="replica-wave-wrap">
                        <svg
                          viewBox="0 0 480 18"
                          preserveAspectRatio="none"
                          className="replica-wave-svg"
                        >
                          <path
                            d="M0 9 Q 30 2, 60 9 T 120 9 T 180 9 T 240 9 T 300 9 T 360 9 T 420 9 T 480 9 V 18 H 0 Z"
                            className="replica-wave-path replica-wave-path--back"
                          />
                          <path
                            d="M0 11 Q 30 16, 60 11 T 120 11 T 180 11 T 240 11 T 300 11 T 360 11 T 420 11 T 480 11 V 18 H 0 Z"
                            className="replica-wave-path replica-wave-path--front"
                          />
                        </svg>
                      </div>
                    )}
                  </div>

                  {/* _PlantZonesSection */}
                  <div ref={zonesAnchorRef} className="replica-zones-wrap">
                    <div className="replica-card-head">
                      <span className="replica-icon-mint" aria-hidden="true">
                        <LayoutGrid size={16} />
                      </span>
                      <div>
                        <p className="replica-card-title">
                          Jalur Tanaman Kebun
                        </p>
                        <p className="replica-sub">
                          3 Baris, kontrol siram dan jadwal alarm
                        </p>
                      </div>
                    </div>

                    <div className="replica-zones-list">
                      {zones.map((zone) => {
                        const expanded = expandedIds.includes(zone.id);
                        return (
                          <div
                            key={zone.id}
                            className={
                              zone.isWatering
                                ? "replica-card replica-card--watering"
                                : "replica-card"
                            }
                          >
                            <div className="replica-zone-top">
                              <div className="replica-zone-left">
                                <span
                                  className={
                                    zone.isWatering
                                      ? "replica-zone-drop replica-zone-drop--on"
                                      : "replica-zone-drop"
                                  }
                                  aria-hidden="true"
                                >
                                  <Droplets size={18} />
                                </span>
                                <div>
                                  <p className="replica-zone-name">
                                    {zone.name}
                                  </p>
                                  <p className="replica-sub">{zone.location}</p>
                                </div>
                              </div>

                              <div className="replica-zone-actions">
                                <button
                                  type="button"
                                  role="switch"
                                  aria-checked={zone.isWatering}
                                  aria-label={`Siram ${zone.name}`}
                                  onClick={() => toggleZoneWater(zone.id)}
                                  className="replica-zone-btn"
                                >
                                  {zone.isWatering ? (
                                    <Square size={12} aria-hidden="true" />
                                  ) : (
                                    <Droplets size={13} aria-hidden="true" />
                                  )}
                                  <span>
                                    {zone.isWatering ? "Matikan" : "Siram"}
                                  </span>
                                </button>

                                <button
                                  type="button"
                                  aria-expanded={expanded}
                                  aria-label={`Buka jadwal ${zone.name}`}
                                  onClick={() => toggleExpandZone(zone.id)}
                                  className="replica-expand-btn"
                                >
                                  {expanded ? (
                                    <ChevronUp size={18} aria-hidden="true" />
                                  ) : (
                                    <ChevronDown size={18} aria-hidden="true" />
                                  )}
                                </button>
                              </div>
                            </div>

                            {zone.isWatering && (
                              <div
                                aria-hidden="true"
                                className="replica-zone-stream"
                              >
                                <span className="replica-zone-stream__bar" />
                              </div>
                            )}

                            <AnimatePresence initial={false}>
                              {expanded && (
                                <motion.div
                                  key="dropdown"
                                  initial={{ opacity: 0, y: -6 }}
                                  animate={{ opacity: 1, y: 0 }}
                                  exit={{ opacity: 0, y: -4 }}
                                  transition={{ duration: 0.2, ease: AGRI_EASE }}
                                  className="replica-dropdown"
                                >
                                <div className="replica-dropdown-head">
                                  <span className="replica-dropdown-title">
                                    <AlarmClock size={13} aria-hidden="true" />
                                    <span>Jadwal alarm harian</span>
                                  </span>
                                  <button
                                    type="button"
                                    onClick={() => addZoneAlarm(zone.id)}
                                    className="replica-add-alarm-btn"
                                  >
                                    <Plus size={13} aria-hidden="true" />
                                    <span>Tambah</span>
                                  </button>
                                </div>

                                {zone.alarms.length === 0 ? (
                                  <p className="replica-sub">
                                    Belum ada jadwal. Tekan Tambah untuk
                                    membuat jadwal baru.
                                  </p>
                                ) : (
                                  <div className="replica-alarm-list">
                                    {zone.alarms.map((alarm, aIdx) => (
                                      <div
                                        key={alarm.id}
                                        className="replica-alarm-item"
                                      >
                                        <div className="replica-alarm-row">
                                          <div className="replica-alarm-time">
                                            <span className="replica-alarm-num num">
                                              #{aIdx + 1}
                                            </span>
                                            <Clock
                                              size={13}
                                              aria-hidden="true"
                                            />
                                            <span className="num">
                                              {alarm.time}
                                            </span>
                                          </div>
                                          <button
                                            type="button"
                                            aria-label={`Hapus jadwal ${alarm.time}`}
                                            onClick={() =>
                                              removeZoneAlarm(zone.id, alarm.id)
                                            }
                                            className="replica-trash-btn"
                                          >
                                            <Trash2
                                              size={14}
                                              aria-hidden="true"
                                            />
                                          </button>
                                        </div>

                                        <div className="replica-alarm-row">
                                          <span className="replica-sub">
                                            Intensitas ({levelDurations[alarm.level]}{" "}
                                            dtk):
                                          </span>
                                          <div className="replica-stepper">
                                            <button
                                              type="button"
                                              aria-label="Kurangi level"
                                              disabled={alarm.level <= 1}
                                              onClick={() =>
                                                stepAlarmLevel(
                                                  zone.id,
                                                  alarm.id,
                                                  -1
                                                )
                                              }
                                              className="replica-step-btn"
                                            >
                                              <Minus
                                                size={12}
                                                aria-hidden="true"
                                              />
                                            </button>
                                            <span className="replica-level-pill num">
                                              Level {alarm.level}
                                            </span>
                                            <button
                                              type="button"
                                              aria-label="Tambah level"
                                              disabled={alarm.level >= 3}
                                              onClick={() =>
                                                stepAlarmLevel(
                                                  zone.id,
                                                  alarm.id,
                                                  1
                                                )
                                              }
                                              className="replica-step-btn"
                                            >
                                              <Plus
                                                size={12}
                                                aria-hidden="true"
                                              />
                                            </button>
                                          </div>
                                        </div>
                                      </div>
                                    ))}
                                  </div>
                                )}
                                </motion.div>
                              )}
                            </AnimatePresence>
                          </div>
                        );
                      })}
                    </div>
                  </div>
                  </motion.div>
                )}

                {view === "pengaturan" && (
                  <motion.div
                    key="pengaturan"
                    initial={{ opacity: 0, x: 14 }}
                    animate={{ opacity: 1, x: 0 }}
                    exit={{ opacity: 0, x: -10 }}
                    transition={{ duration: 0.22, ease: AGRI_EASE }}
                    className="replica-stack"
                  >
                  <div className="replica-greeting">
                    <h3>Pengaturan</h3>
                    <p className="replica-sub num">
                      {isConnected
                        ? "FP-Desa-01, Sinyal WiFi kuat (-58 dBm)"
                        : "Belum ada alat tersambung"}
                    </p>
                  </div>

                  <div className="replica-card-head">
                    <span className="replica-icon-mint" aria-hidden="true">
                      <Router size={16} />
                    </span>
                    <div>
                      <p className="replica-card-title">Kotak Alat Kebun</p>
                      <p className="replica-sub">
                        Status koneksi perangkat pemilik
                      </p>
                    </div>
                  </div>

                  <div className="replica-card replica-settings-card">
                    <div className="replica-zone-left">
                      <span
                        className={
                          isConnected
                            ? "replica-icon-mint replica-icon-mint--lg"
                            : "replica-zone-drop"
                        }
                        aria-hidden="true"
                      >
                        {isConnected ? (
                          <CheckCircle2 size={20} />
                        ) : (
                          <Link2Off size={20} />
                        )}
                      </span>
                      <div>
                        <p className="replica-zone-name">
                          {isConnected
                            ? "Kotak Kebun Utama"
                            : "Alat Belum Tersambung"}
                        </p>
                        <p className="replica-sub num">
                          {isConnected
                            ? "ID: FP-Desa-01, Tersambung"
                            : "Hubungkan agar penyiraman bisa dimulai"}
                        </p>
                      </div>
                    </div>

                    {isConnected ? (
                      <button
                        type="button"
                        onClick={toggleConnection}
                        className="replica-disconnect-btn"
                      >
                        <Link2Off size={14} aria-hidden="true" />
                        <span>Putuskan / Ganti ID Alat</span>
                      </button>
                    ) : (
                      <button
                        type="button"
                        onClick={toggleConnection}
                        className="replica-connect-btn"
                      >
                        <Link2 size={14} aria-hidden="true" />
                        <span>Sambungkan Alat</span>
                      </button>
                    )}
                  </div>

                  <div className="replica-card-head">
                    <span className="replica-icon-mint" aria-hidden="true">
                      <Gauge size={16} />
                    </span>
                    <div>
                      <p className="replica-card-title">
                        Durasi Tiap Level Siram
                      </p>
                      <p className="replica-sub">
                        Waktu siram otomatis untuk Level 1, 2, dan 3
                      </p>
                    </div>
                  </div>

                  <div className="replica-card replica-levels-card">
                    {([1, 2, 3] as const).map((lvl) => (
                      <div key={lvl} className="replica-level-row">
                        <span className="replica-level-badge">Level {lvl}</span>
                        <div className="replica-stepper">
                          <button
                            type="button"
                            aria-label={`Kurangi durasi Level ${lvl}`}
                            disabled={levelDurations[lvl] <= 5}
                            onClick={() => stepLevelDuration(lvl, -5)}
                            className="replica-step-btn"
                          >
                            <Minus size={13} aria-hidden="true" />
                          </button>
                          <span className="replica-duration-val num">
                            {levelDurations[lvl]} dtk
                          </span>
                          <button
                            type="button"
                            aria-label={`Tambah durasi Level ${lvl}`}
                            disabled={levelDurations[lvl] >= 120}
                            onClick={() => stepLevelDuration(lvl, 5)}
                            className="replica-step-btn"
                          >
                            <Plus size={13} aria-hidden="true" />
                          </button>
                        </div>
                      </div>
                    ))}
                  </div>
                  </motion.div>
                )}

                {view === "notifikasi" && (
                  <motion.div
                    key="notifikasi"
                    initial={{ opacity: 0, x: 14 }}
                    animate={{ opacity: 1, x: 0 }}
                    exit={{ opacity: 0, x: -10 }}
                    transition={{ duration: 0.22, ease: AGRI_EASE }}
                    className="replica-stack"
                  >
                  <div className="replica-notif-head">
                    <button
                      type="button"
                      onClick={() => setView("beranda")}
                      className="replica-back-btn"
                    >
                      <ArrowLeft size={15} aria-hidden="true" />
                      <span>Kembali</span>
                    </button>
                    <h3>Notifikasi</h3>
                  </div>

                  <div className="replica-zones-list">
                    {notifications.map((item) => (
                      <div key={item.id} className="replica-card">
                        <p className="replica-zone-name">{item.title}</p>
                        <p className="replica-sub">{item.detail}</p>
                      </div>
                    ))}
                  </div>
                  </motion.div>
                )}
              </AnimatePresence>
            </div>

            {/* Floating SnackBar (from lib/widgets/common.dart) */}
            <AnimatePresence>
              {snackMsg && (
                <motion.div
                  role="status"
                  initial={{ opacity: 0, y: 10 }}
                  animate={{ opacity: 1, y: 0 }}
                  exit={{ opacity: 0, y: 8 }}
                  transition={{ duration: 0.2 }}
                  className="replica-snack"
                >
                  {snackMsg}
                </motion.div>
              )}
            </AnimatePresence>

            {/* Bottom Navigation (_BottomNav) */}
            <div className="replica-bottom-nav">
              <button
                type="button"
                aria-current={view === "beranda" ? "page" : undefined}
                onClick={() => {
                  setView("beranda");
                  setGuideTab("beranda");
                }}
                className={
                  view === "beranda"
                    ? "replica-nav-btn replica-nav-btn--active"
                    : "replica-nav-btn"
                }
              >
                <span className="replica-nav-pill-wrap">
                  {view === "beranda" && (
                    <motion.span
                      layoutId="replica-bottom-pill"
                      aria-hidden="true"
                      className="replica-nav-pill"
                      transition={AGRI_SPRING}
                    />
                  )}
                  <Leaf
                    size={18}
                    className="replica-nav-icon"
                    aria-hidden="true"
                  />
                </span>
                <span className="replica-nav-label">Beranda</span>
              </button>

              <button
                type="button"
                aria-current={view === "pengaturan" ? "page" : undefined}
                onClick={() => {
                  setView("pengaturan");
                  setGuideTab("pengaturan");
                }}
                className={
                  view === "pengaturan"
                    ? "replica-nav-btn replica-nav-btn--active"
                    : "replica-nav-btn"
                }
              >
                <span className="replica-nav-pill-wrap">
                  {view === "pengaturan" && (
                    <motion.span
                      layoutId="replica-bottom-pill"
                      aria-hidden="true"
                      className="replica-nav-pill"
                      transition={AGRI_SPRING}
                    />
                  )}
                  <Settings
                    size={18}
                    className="replica-nav-icon"
                    aria-hidden="true"
                  />
                </span>
                <span className="replica-nav-label">Pengaturan</span>
              </button>
            </div>
          </motion.div>
          <p className="studio-hint">
            {!hasInteracted ? (
              <span aria-hidden="true" className="studio-hint__dot" />
            ) : null}
            <span>
              Coba sentuh langsung: nyalakan kran, atur timer, atau buka jadwal
              tiap baris.
            </span>
          </p>
        </motion.div>
      </div>
    </section>
  );
}
