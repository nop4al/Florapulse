"use client";

import { useEffect, useRef, useState } from "react";
import { animate, motion, useInView, useReducedMotion } from "framer-motion";
import { ArrowRight, Leaf, Lock, ShieldCheck, Smartphone } from "lucide-react";
import { AGRI_EASE, AGRI_SPRING } from "@/lib/motion";

type FactGlyphKind = "manifold" | "owner" | "timer";

interface FactItem {
  target: number;
  suffix: string;
  title: string;
  desc: string;
  glyph: FactGlyphKind;
  span: "half" | "wide";
}

const FACTS: FactItem[] = [
  {
    target: 3,
    suffix: "",
    title: "Jalur tanaman terpisah",
    desc: "Bedengan depan, rak bibit, dan area buah bisa disiram sendiri sesuai kebutuhan airnya.",
    glyph: "manifold",
    span: "half",
  },
  {
    target: 1,
    suffix: "",
    title: "HP pemilik pemegang kendali",
    desc: "Hanya ponsel pemilik yang bisa membuka air agar kebun aman dari sentuhan orang lain.",
    glyph: "owner",
    span: "half",
  },
  {
    target: 3,
    suffix: " jam",
    title: "Pengaman otomatis",
    desc: "Jika lama tidak dipakai, kunci terlepas sendiri agar alat tetap aman dan mudah disambung ulang.",
    glyph: "timer",
    span: "wide",
  },
];

function FactMicroGlyph({ kind, delay }: { kind: FactGlyphKind; delay: number }) {
  if (kind === "manifold") {
    return (
      <svg
        viewBox="0 0 32 32"
        width={32}
        height={32}
        aria-hidden="true"
        className="fact-micro-svg"
      >
        <motion.path
          d="M16 4v8M16 12C16 16 7 16 7 20v6M16 12v14M16 12c0 4 9 4 9 8v6"
          initial={{ pathLength: 0 }}
          whileInView={{ pathLength: 1 }}
          viewport={{ once: false, amount: "some" }}
          transition={{ duration: 0.7, delay, ease: AGRI_EASE }}
          className="fact-svg-path"
        />
      </svg>
    );
  }

  if (kind === "owner") {
    return (
      <svg
        viewBox="0 0 32 32"
        width={32}
        height={32}
        aria-hidden="true"
        className="fact-micro-svg"
      >
        <motion.rect
          x="8"
          y="4"
          width="16"
          height="24"
          rx="3"
          initial={{ pathLength: 0 }}
          whileInView={{ pathLength: 1 }}
          viewport={{ once: false, amount: "some" }}
          transition={{ duration: 0.6, delay, ease: AGRI_EASE }}
          className="fact-svg-path"
        />
        <motion.path
          d="M12.5 16l2.5 2.5 4.5-5"
          initial={{ pathLength: 0 }}
          whileInView={{ pathLength: 1 }}
          viewport={{ once: false, amount: "some" }}
          transition={{ duration: 0.45, delay: delay + 0.25, ease: AGRI_EASE }}
          className="fact-svg-path"
        />
      </svg>
    );
  }

  return (
    <svg
      viewBox="0 0 32 32"
      width={32}
      height={32}
      aria-hidden="true"
      className="fact-micro-svg"
    >
      <motion.circle
        cx="16"
        cy="17"
        r="10"
        initial={{ pathLength: 0 }}
        whileInView={{ pathLength: 1 }}
        viewport={{ once: false, amount: "some" }}
        transition={{ duration: 0.7, delay, ease: AGRI_EASE }}
        className="fact-svg-path"
      />
      <motion.path
        d="M16 11v6l4 2M13 4h6"
        initial={{ pathLength: 0 }}
        whileInView={{ pathLength: 1 }}
        viewport={{ once: false, amount: "some" }}
        transition={{ duration: 0.45, delay: delay + 0.22, ease: AGRI_EASE }}
        className="fact-svg-path"
      />
    </svg>
  );
}

const CHANNEL_PILLS = ["Bedengan", "Bibit", "Buah"];
const TIMER_STAGES = ["Aktif", "Siaga", "Aman"];

function BentoVisual({ kind }: { kind: FactGlyphKind }) {
  const prefersReducedMotion = useReducedMotion();
  const [step, setStep] = useState(0);

  useEffect(() => {
    if (prefersReducedMotion) return;
    const id = window.setInterval(() => {
      setStep((prev) => prev + 1);
    }, 1800);
    return () => window.clearInterval(id);
  }, [prefersReducedMotion]);

  if (kind === "manifold") {
    const mode = prefersReducedMotion ? 3 : step % 4;
    return (
      <div className="bento-channels" aria-hidden="true">
        {CHANNEL_PILLS.map((label, idx) => {
          const isLit = mode === 3 || mode === idx;
          return (
            <motion.span
              key={label}
              animate={isLit ? { scale: 1.04 } : { scale: 1 }}
              transition={AGRI_SPRING}
              className={
                isLit
                  ? "bento-channel-pill bento-channel-pill--active"
                  : "bento-channel-pill"
              }
            >
              {label}
            </motion.span>
          );
        })}
      </div>
    );
  }

  if (kind === "owner") {
    return (
      <div className="bento-lock-strip" aria-hidden="true">
        <span className="bento-node">
          <Smartphone size={14} />
          <span>HP Pemilik</span>
        </span>
        <motion.span
          animate={
            prefersReducedMotion
              ? undefined
              : { x: [0, 4, 0], opacity: [0.65, 1, 0.65] }
          }
          transition={{ duration: 1.8, repeat: Infinity, ease: "easeInOut" }}
          className="bento-link-line"
        >
          <ArrowRight size={13} />
        </motion.span>
        <motion.span
          animate={
            prefersReducedMotion ? undefined : { scale: [1, 1.03, 1] }
          }
          transition={{ duration: 2.4, repeat: Infinity, ease: "easeInOut" }}
          className="bento-node bento-node--locked"
        >
          <Lock size={13} />
          <span>Alat Kebun</span>
        </motion.span>
      </div>
    );
  }

  const activeStage = prefersReducedMotion ? 2 : step % TIMER_STAGES.length;
  return (
    <div className="bento-timeline" aria-hidden="true">
      {TIMER_STAGES.map((stage, idx) => {
        const isLit = idx <= activeStage;
        const isCurrent = idx === activeStage;
        return (
          <div key={stage} className="inline-flex items-center gap-2">
            <motion.span
              animate={isCurrent ? { scale: 1.05 } : { scale: 1 }}
              transition={AGRI_SPRING}
              className={
                isLit ? "bento-stage bento-stage--safe" : "bento-stage"
              }
            >
              {idx === 2 ? <ShieldCheck size={14} /> : null}
              <span>{stage}</span>
            </motion.span>
            {idx < TIMER_STAGES.length - 1 ? (
              <span
                className={
                  idx < activeStage
                    ? "bento-stage-dash bento-stage-dash--lit"
                    : "bento-stage-dash"
                }
              />
            ) : null}
          </div>
        );
      })}
    </div>
  );
}

function AnimatedCount({
  target,
  suffix,
}: {
  target: number;
  suffix: string;
}) {
  const prefersReducedMotion = useReducedMotion();
  const ref = useRef<HTMLSpanElement>(null);
  const inView = useInView(ref, { once: false, amount: "some" });
  const [value, setValue] = useState<number>(0);

  useEffect(() => {
    if (prefersReducedMotion || !inView) return;
    const controls = animate(0, target, {
      duration: 0.85,
      ease: AGRI_EASE,
      onUpdate: (latest) => setValue(Math.round(latest)),
    });
    return () => controls.stop();
  }, [inView, target, prefersReducedMotion]);

  const displayedValue = prefersReducedMotion ? target : value;

  return (
    <motion.span
      ref={ref}
      initial={prefersReducedMotion ? false : { scale: 0.82, opacity: 0.6 }}
      whileInView={{ scale: 1, opacity: 1 }}
      viewport={{ once: false, amount: "some" }}
      transition={AGRI_SPRING}
      className="fact-figure"
    >
      {displayedValue}
      {suffix}
    </motion.span>
  );
}

export function GardenFacts() {
  const handleCardPointerMove = (e: React.PointerEvent<HTMLElement>) => {
    if (e.pointerType !== "mouse") return;
    const rect = e.currentTarget.getBoundingClientRect();
    if (!rect.width || !rect.height) return;
    const px = ((e.clientX - rect.left) / rect.width) * 100;
    const py = ((e.clientY - rect.top) / rect.height) * 100;
    e.currentTarget.style.setProperty("--spot-x", `${px.toFixed(1)}%`);
    e.currentTarget.style.setProperty("--spot-y", `${py.toFixed(1)}%`);
    e.currentTarget.style.setProperty("--spot-opacity", "1");
  };

  const handleCardPointerLeave = (e: React.PointerEvent<HTMLElement>) => {
    e.currentTarget.style.setProperty("--spot-opacity", "0");
  };

  return (
    <section id="manfaat" className="facts-section">
      <div className="container">
        <div className="section-head-app">
          <motion.div
            initial={{ scale: 0.7, rotate: -14, opacity: 0 }}
            whileInView={{ scale: 1, rotate: 0, opacity: 1 }}
            whileHover={{ rotate: 10, scale: 1.08 }}
            viewport={{ once: false, amount: 0.12 }}
            transition={AGRI_SPRING}
            className="section-icon-box"
            aria-hidden="true"
          >
            <Leaf size={20} />
          </motion.div>
          <div className="section-head-copy">
            <motion.h2
              initial={{ y: 24, opacity: 0 }}
              whileInView={{ y: 0, opacity: 1 }}
              viewport={{ once: false, amount: 0.12 }}
              transition={{ duration: 0.55, ease: AGRI_EASE }}
            >
              Kenapa memakai FloraPulse?
            </motion.h2>
            <motion.p
              initial={{ y: 18, opacity: 0 }}
              whileInView={{ y: 0, opacity: 1 }}
              viewport={{ once: false, amount: 0.12 }}
              transition={{ duration: 0.55, delay: 0.08, ease: AGRI_EASE }}
              className="lead"
            >
              Merawat tanaman jadi lebih ringan tanpa harus bolak-balik membuka
              kran.
            </motion.p>
          </div>
        </div>

        <div className="facts-grid">
          {FACTS.map((item, idx) => (
            <motion.article
              key={item.title}
              initial={{ y: 36, opacity: 0, scale: 0.96 }}
              whileInView={{ y: 0, opacity: 1, scale: 1 }}
              whileHover={{ y: -6, scale: 1.01 }}
              onPointerMove={handleCardPointerMove}
              onPointerLeave={handleCardPointerLeave}
              viewport={{ once: false, amount: 0.12 }}
              transition={{
                duration: 0.58,
                delay: idx * 0.1,
                ease: AGRI_EASE,
              }}
              className={
                item.span === "wide"
                  ? "fact-column fact-bento--wide"
                  : "fact-column fact-bento--half"
              }
            >
              <motion.span
                aria-hidden="true"
                initial={{ scaleX: 0.25 }}
                whileInView={{ scaleX: 1 }}
                viewport={{ once: false, amount: "some" }}
                transition={{
                  duration: 0.55,
                  delay: idx * 0.1,
                  ease: AGRI_EASE,
                }}
                className="fact-bar"
              />
              <div className="fact-bento-main">
                <div className="fact-top-row">
                  <AnimatedCount target={item.target} suffix={item.suffix} />
                  <span className="fact-glyph-box" aria-hidden="true">
                    <FactMicroGlyph kind={item.glyph} delay={0.1 + idx * 0.08} />
                  </span>
                </div>
                <div className="fact-copy-block">
                  <h3>{item.title}</h3>
                  <p className="fact-desc">{item.desc}</p>
                </div>
                <BentoVisual kind={item.glyph} />
              </div>
            </motion.article>
          ))}
        </div>
      </div>
    </section>
  );
}
