"use client";

import React, { useEffect, useRef, useState } from "react";
import {
  motion,
  useInView,
  useMotionValue,
  useReducedMotion,
  useScroll,
  useSpring,
  useTransform,
} from "framer-motion";
import { Droplets, Power, Smartphone } from "lucide-react";
import {
  AGRI_EASE,
  AGRI_SPRING,
  AGRI_TACTILE,
  MagneticWrap,
  NumberRoll,
} from "@/lib/motion";

const HERO_WORDS = ["Siram", "kebun", "cukup", "dari", "HP."];

const PLANT_ROWS = [
  {
    id: "baris-1",
    name: "Baris 1",
    crop: "Bedengan Depan",
    pathD: "M 240 2 C 240 36, 80 34, 80 70",
    nodeX: 80,
  },
  {
    id: "baris-2",
    name: "Baris 2",
    crop: "Rak Bibit & Semai",
    pathD: "M 240 2 L 240 70",
    nodeX: 240,
  },
  {
    id: "baris-3",
    name: "Baris 3",
    crop: "Hortikultura & Buah",
    pathD: "M 240 2 C 240 36, 400 34, 400 70",
    nodeX: 400,
  },
];

const DEMO_PRESETS: Record<string, boolean>[] = [
  { "baris-1": true, "baris-2": false, "baris-3": true },
  { "baris-1": true, "baris-2": true, "baris-3": false },
  { "baris-1": false, "baris-2": true, "baris-3": true },
  { "baris-1": true, "baris-2": true, "baris-3": true },
];

export function HeroStage() {
  const sectionRef = useRef<HTMLElement>(null);
  const heroInView = useInView(sectionRef, { once: false, amount: 0.1 });
  const prefersReducedMotion = useReducedMotion();
  const [userTouched, setUserTouched] = useState(false);
  const demoPlaying = !prefersReducedMotion && !userTouched;

  const [rowStates, setRowStates] = useState<Record<string, boolean>>(
    DEMO_PRESETS[0]
  );
  const presetIdxRef = useRef(0);

  const { scrollYProgress } = useScroll({
    target: sectionRef,
    offset: ["start start", "end start"],
  });
  const diagramY = useTransform(scrollYProgress, [0, 1], [0, -28]);

  const rawTiltX = useMotionValue(0);
  const rawTiltY = useMotionValue(0);
  const rotateY = useSpring(useTransform(rawTiltX, [-0.5, 0.5], [-5.5, 5.5]), {
    stiffness: 220,
    damping: 26,
  });
  const rotateX = useSpring(useTransform(rawTiltY, [-0.5, 0.5], [5.5, -5.5]), {
    stiffness: 220,
    damping: 26,
  });

  useEffect(() => {
    if (!demoPlaying) return;
    const id = window.setInterval(() => {
      presetIdxRef.current = (presetIdxRef.current + 1) % DEMO_PRESETS.length;
      setRowStates(DEMO_PRESETS[presetIdxRef.current]);
    }, 3600);
    return () => window.clearInterval(id);
  }, [demoPlaying]);

  const activeCount = PLANT_ROWS.filter((row) => rowStates[row.id]).length;
  const anyActive = activeCount > 0;

  const toggleAll = () => {
    setUserTouched(true);
    const nextValue = !anyActive;
    setRowStates({
      "baris-1": nextValue,
      "baris-2": nextValue,
      "baris-3": nextValue,
    });
  };

  const toggleRow = (id: string) => {
    setUserTouched(true);
    setRowStates((prev) => ({
      ...prev,
      [id]: !prev[id],
    }));
  };

  const handleDiagramPointerMove = (e: React.PointerEvent<HTMLDivElement>) => {
    if (e.pointerType !== "mouse") return;
    const rect = e.currentTarget.getBoundingClientRect();
    if (!rect.width || !rect.height) return;
    const px = (e.clientX - rect.left) / rect.width;
    const py = (e.clientY - rect.top) / rect.height;
    rawTiltX.set(px - 0.5);
    rawTiltY.set(py - 0.5);
    e.currentTarget.style.setProperty("--spot-x", `${(px * 100).toFixed(1)}%`);
    e.currentTarget.style.setProperty("--spot-y", `${(py * 100).toFixed(1)}%`);
    e.currentTarget.style.setProperty("--spot-opacity", "1");
  };

  const handleDiagramPointerLeave = (e: React.PointerEvent<HTMLDivElement>) => {
    rawTiltX.set(0);
    rawTiltY.set(0);
    e.currentTarget.style.setProperty("--spot-opacity", "0");
  };

  return (
    <section ref={sectionRef} id="top" className="hero-section">
      <span aria-hidden="true" className="hero-grid-bg" />
      <span aria-hidden="true" className="hero-bg-aura" />
      <svg
        viewBox="0 0 1200 540"
        preserveAspectRatio="none"
        aria-hidden="true"
        className="hero-backdrop-svg"
      >
        <path
          d="M-40 420 Q 260 320, 560 410 T 1240 340"
          className="hero-backdrop-path"
        />
        <path
          d="M-40 490 Q 320 390, 640 470 T 1240 420"
          className="hero-backdrop-path"
        />
        <path
          d="M680 -20 Q 860 140, 1220 90"
          className="hero-backdrop-path"
        />
      </svg>

      <div className="container hero-grid">
        <div className="hero-copy">
          <h1>
            {HERO_WORDS.map((word, idx) => {
              const isLast = idx === HERO_WORDS.length - 1;
              return (
                <React.Fragment key={word}>
                  {isLast ? (
                    <span className="hero-accent-word">
                      <span className="word-mask">
                        <motion.span
                          className="word-mask__inner"
                          initial={{ y: "110%", opacity: 0 }}
                          animate={
                            heroInView
                              ? { y: "0%", opacity: 1 }
                              : { y: "110%", opacity: 0 }
                          }
                          transition={{
                            duration: 0.58,
                            delay: idx * 0.065,
                            ease: AGRI_EASE,
                          }}
                        >
                          {word}
                        </motion.span>
                      </span>
                      <svg
                        viewBox="0 0 100 12"
                        preserveAspectRatio="none"
                        aria-hidden="true"
                        className="hero-accent-line"
                      >
                        <motion.path
                          d="M2 8 Q 48 2, 98 7"
                          initial={{ pathLength: 0 }}
                          animate={{ pathLength: heroInView ? 1 : 0 }}
                          transition={{
                            duration: 0.65,
                            delay: 0.45,
                            ease: AGRI_EASE,
                          }}
                          className="hero-accent-line__path"
                        />
                      </svg>
                    </span>
                  ) : (
                    <>
                      <span className="word-mask">
                        <motion.span
                          className="word-mask__inner"
                          initial={{ y: "110%", opacity: 0 }}
                          animate={
                            heroInView
                              ? { y: "0%", opacity: 1 }
                              : { y: "110%", opacity: 0 }
                          }
                          transition={{
                            duration: 0.58,
                            delay: idx * 0.065,
                            ease: AGRI_EASE,
                          }}
                        >
                          {word}
                        </motion.span>
                      </span>{" "}
                    </>
                  )}
                </React.Fragment>
              );
            })}
          </h1>

          <motion.p
            initial={{ y: 20, opacity: 0 }}
            animate={heroInView ? { y: 0, opacity: 1 } : { y: 20, opacity: 0 }}
            transition={{ duration: 0.55, delay: 0.24, ease: AGRI_EASE }}
            className="lead"
          >
            Nyalakan air dari mana saja, atau atur jadwal siram otomatis setiap
            hari.
          </motion.p>

          <motion.div
            initial={{ y: 20, opacity: 0 }}
            animate={heroInView ? { y: 0, opacity: 1 } : { y: 20, opacity: 0 }}
            transition={{ duration: 0.55, delay: 0.34, ease: AGRI_EASE }}
            className="hero-actions"
          >
            <MagneticWrap>
              <motion.a
                href="#unduh"
                whileHover={{ y: -2, scale: 1.02 }}
                whileTap={{ scale: 0.97 }}
                transition={AGRI_TACTILE}
                className="btn btn--primary"
              >
                <span aria-hidden="true" className="btn-sheen" />
                <span>Unduh aplikasi</span>
              </motion.a>
            </MagneticWrap>
            <motion.a
              href="#tampilan"
              whileHover={{ y: -2, scale: 1.02 }}
              whileTap={{ scale: 0.97 }}
              transition={AGRI_TACTILE}
              className="btn"
            >
              Lihat tampilan aplikasi
            </motion.a>
          </motion.div>
        </div>

        <motion.div
          style={prefersReducedMotion ? undefined : { y: diagramY }}
          className="hero-diagram-perspective"
        >
          <motion.div
            role="region"
            aria-label="Diagram alur penyiraman FloraPulse"
            onPointerMove={handleDiagramPointerMove}
            onPointerLeave={handleDiagramPointerLeave}
            style={{ rotateX, rotateY }}
            initial={{ y: 32, opacity: 0, scale: 0.96 }}
            animate={
              heroInView
                ? { y: 0, opacity: 1, scale: 1 }
                : { y: 32, opacity: 0, scale: 0.96 }
            }
            transition={{ duration: 0.62, delay: 0.14, ease: AGRI_EASE }}
            className="hero-diagram"
          >
            {anyActive ? (
              <motion.span
                aria-hidden="true"
                initial={{ opacity: 0 }}
                animate={{ opacity: 0.9 }}
                transition={{ duration: 0.4, ease: AGRI_EASE }}
                className="hero-diagram__glow"
              />
            ) : null}

            <div className="hero-diagram__head">
              <div className="hero-diagram__brand">
                <div className="hero-logo-stage">
                  {anyActive ? (
                    <>
                      <motion.span
                        aria-hidden="true"
                        className="hero-logo-ring"
                        animate={{ scale: [1, 1.24], opacity: [0.5, 0] }}
                        transition={{
                          duration: 2.2,
                          repeat: Infinity,
                          ease: "easeOut",
                        }}
                      />
                      <motion.span
                        aria-hidden="true"
                        className="hero-logo-ring"
                        animate={{ scale: [1, 1.24], opacity: [0.45, 0] }}
                        transition={{
                          duration: 2.2,
                          delay: 1.1,
                          repeat: Infinity,
                          ease: "easeOut",
                        }}
                      />
                    </>
                  ) : null}
                  <motion.img
                    src="/images/logo.png"
                    alt="Logo FloraPulse"
                    width={44}
                    height={44}
                    animate={
                      anyActive && !prefersReducedMotion
                        ? { y: [0, -3, 0] }
                        : { y: 0 }
                    }
                    transition={
                      anyActive && !prefersReducedMotion
                        ? { duration: 2.4, repeat: Infinity, ease: "easeInOut" }
                        : { duration: 0.25 }
                    }
                    className="hero-logo-img"
                  />
                </div>
                <div>
                  <div className="hero-diagram__title">
                    <Smartphone size={14} aria-hidden="true" />
                    <span>Dari HP Anda</span>
                  </div>
                  <p className="hero-diagram__sub">
                    <NumberRoll value={activeCount} /> dari 3 baris sedang
                    dialiri air
                  </p>
                </div>
              </div>

              <motion.button
                type="button"
                onClick={toggleAll}
                aria-pressed={anyActive}
                whileTap={{ scale: 0.96 }}
                transition={AGRI_TACTILE}
                className={`hero-toggle-btn ${
                  anyActive
                    ? "hero-toggle-btn--stop"
                    : "hero-toggle-btn--start"
                }`}
              >
                <Power size={15} aria-hidden="true" />
                <span>{anyActive ? "Hentikan semua" : "Nyalakan semua"}</span>
              </motion.button>
            </div>

            <div aria-hidden="true" className="hero-diagram__divider" />

            <svg
              viewBox="0 0 480 72"
              preserveAspectRatio="none"
              aria-hidden="true"
              className="hero-manifold-svg"
            >
              {PLANT_ROWS.map((row, idx) => {
                const isOn = Boolean(rowStates[row.id]);
                return (
                  <g key={row.id}>
                    <motion.path
                      d={row.pathD}
                      initial={{ pathLength: 0 }}
                      animate={{ pathLength: heroInView ? 1 : 0 }}
                      transition={{
                        duration: 0.65,
                        delay: 0.14 + idx * 0.08,
                        ease: AGRI_EASE,
                      }}
                      className="manifold-pipe"
                    />
                    {isOn ? (
                      <>
                        <path d={row.pathD} className="manifold-pipe-flow" />
                        <circle r="4.5" className="manifold-bead">
                          <animateMotion
                            dur="1.4s"
                            repeatCount="indefinite"
                            path={row.pathD}
                          />
                        </circle>
                        <circle r="3.5" className="manifold-bead">
                          <animateMotion
                            dur="1.4s"
                            begin="0.7s"
                            repeatCount="indefinite"
                            path={row.pathD}
                          />
                        </circle>
                      </>
                    ) : null}
                    <circle
                      cx={row.nodeX}
                      cy={67}
                      r={isOn ? 5 : 4}
                      className={
                        isOn
                          ? "manifold-node manifold-node--on"
                          : "manifold-node"
                      }
                    />
                  </g>
                );
              })}
              <circle
                cx={240}
                cy={5}
                r={4.5}
                className={
                  anyActive
                    ? "manifold-node manifold-node--on"
                    : "manifold-node"
                }
              />
            </svg>

            <div className="hero-zone-grid">
              {PLANT_ROWS.map((row, idx) => {
                const isOn = Boolean(rowStates[row.id]);
                return (
                  <motion.button
                    key={row.id}
                    type="button"
                    role="switch"
                    aria-checked={isOn}
                    onClick={() => toggleRow(row.id)}
                    initial={{ opacity: 0, y: 18 }}
                    animate={
                      heroInView
                        ? { opacity: 1, y: 0 }
                        : { opacity: 0, y: 18 }
                    }
                    whileHover={{ y: -4 }}
                    whileTap={{ scale: 0.97 }}
                    transition={{
                      opacity: { duration: 0.45, delay: 0.28 + idx * 0.08, ease: AGRI_EASE },
                      y: { duration: 0.45, delay: 0.28 + idx * 0.08, ease: AGRI_EASE },
                      scale: AGRI_TACTILE,
                    }}
                    className={`hero-zone-card ${
                      isOn ? "hero-zone-card--on" : ""
                    }`}
                  >
                    <div className="hero-zone-card__top">
                      <motion.span
                        animate={isOn ? { scale: [1, 1.14, 1] } : { scale: 1 }}
                        transition={{ duration: 0.35, ease: AGRI_EASE }}
                        className={
                          isOn
                            ? "hero-row-icon hero-row-icon--on"
                            : "hero-row-icon"
                        }
                        aria-hidden="true"
                      >
                        <Droplets size={16} />
                      </motion.span>
                      <span
                        aria-hidden="true"
                        className={
                          isOn ? "hero-switch hero-switch--on" : "hero-switch"
                        }
                      >
                        <motion.span
                          layout
                          transition={AGRI_SPRING}
                          className="hero-switch__thumb"
                        />
                      </span>
                    </div>
                    <span className="hero-row-text">
                      <span className="hero-row-head-line">
                        <strong>{row.name}</strong>
                        <span
                          className={`hero-row-status ${
                            isOn ? "hero-row-status--on" : ""
                          }`}
                        >
                          {isOn ? "Mengalir" : "Siaga"}
                        </span>
                      </span>
                      <small>{row.crop}</small>
                    </span>
                    <span className="hero-zone-card__bar" aria-hidden="true">
                      <motion.span
                        className={
                          isOn
                            ? "hero-zone-card__fill hero-zone-card__fill--on"
                            : "hero-zone-card__fill"
                        }
                        initial={false}
                        animate={{
                          scaleX: isOn ? 1 : 0.12,
                          opacity: isOn ? 1 : 0.35,
                        }}
                        transition={{ duration: 0.35, ease: AGRI_EASE }}
                      />
                    </span>
                  </motion.button>
                );
              })}
            </div>
          </motion.div>
        </motion.div>
      </div>
    </section>
  );
}
