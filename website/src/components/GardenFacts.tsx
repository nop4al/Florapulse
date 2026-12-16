"use client";

import { useEffect, useRef, useState } from "react";
import { animate, motion, useInView } from "framer-motion";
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
          viewport={{ once: true, amount: "some" }}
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
          viewport={{ once: true, amount: "some" }}
          transition={{ duration: 0.6, delay, ease: AGRI_EASE }}
          className="fact-svg-path"
        />
        <motion.path
          d="M12.5 16l2.5 2.5 4.5-5"
          initial={{ pathLength: 0 }}
          whileInView={{ pathLength: 1 }}
          viewport={{ once: true, amount: "some" }}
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
        viewport={{ once: true, amount: "some" }}
        transition={{ duration: 0.7, delay, ease: AGRI_EASE }}
        className="fact-svg-path"
      />
      <motion.path
        d="M16 11v6l4 2M13 4h6"
        initial={{ pathLength: 0 }}
        whileInView={{ pathLength: 1 }}
        viewport={{ once: true, amount: "some" }}
        transition={{ duration: 0.45, delay: delay + 0.22, ease: AGRI_EASE }}
        className="fact-svg-path"
      />
    </svg>
  );
}

function BentoVisual({ kind }: { kind: FactGlyphKind }) {
  if (kind === "manifold") {
    return (
      <div className="bento-channels" aria-hidden="true">
        <span className="bento-channel-pill bento-channel-pill--active">
          Bedengan
        </span>
        <span className="bento-channel-pill bento-channel-pill--active">
          Bibit
        </span>
        <span className="bento-channel-pill">Buah</span>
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
        <span className="bento-link-line">
          <ArrowRight size={13} />
        </span>
        <span className="bento-node bento-node--locked">
          <Lock size={13} />
          <span>Alat Kebun</span>
        </span>
      </div>
    );
  }

  return (
    <div className="bento-timeline" aria-hidden="true">
      <span className="bento-stage">Aktif</span>
      <span className="bento-stage-dash" />
      <span className="bento-stage">Siaga</span>
      <span className="bento-stage-dash" />
      <span className="bento-stage bento-stage--safe">
        <ShieldCheck size={14} />
        <span>Aman</span>
      </span>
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
  const ref = useRef<HTMLSpanElement>(null);
  const inView = useInView(ref, { once: true, amount: "some" });
  const [value, setValue] = useState<number>(target);
  const hasPlayedRef = useRef(false);

  useEffect(() => {
    if (!inView || hasPlayedRef.current) return;
    hasPlayedRef.current = true;
    const controls = animate(0, target, {
      duration: 0.75,
      ease: AGRI_EASE,
      onUpdate: (latest) => setValue(Math.round(latest)),
    });
    return () => controls.stop();
  }, [inView, target]);

  return (
    <span ref={ref} className="fact-figure">
      {value}
      {suffix}
    </span>
  );
}

export function GardenFacts() {
  return (
    <section id="manfaat" className="facts-section">
      <div className="container">
        <div className="section-head-app">
          <motion.div
            whileHover={{ rotate: 10, scale: 1.08 }}
            transition={AGRI_SPRING}
            className="section-icon-box"
            aria-hidden="true"
          >
            <Leaf size={20} />
          </motion.div>
          <div className="section-head-copy">
            <motion.h2
              initial={{ y: 18, opacity: 0.9 }}
              whileInView={{ y: 0, opacity: 1 }}
              viewport={{ once: true, amount: "some" }}
              transition={{ duration: 0.5, ease: AGRI_EASE }}
            >
              Kenapa memakai FloraPulse?
            </motion.h2>
            <p className="lead">
              Merawat tanaman jadi lebih ringan tanpa harus bolak-balik membuka
              kran.
            </p>
          </div>
        </div>

        <div className="facts-grid">
          {FACTS.map((item, idx) => (
            <motion.article
              key={item.title}
              initial={{ y: 22, opacity: 0.9 }}
              whileInView={{ y: 0, opacity: 1 }}
              whileHover={{ y: -4 }}
              viewport={{ once: true, amount: "some" }}
              transition={{
                duration: 0.55,
                delay: idx * 0.09,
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
                viewport={{ once: true, amount: "some" }}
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
