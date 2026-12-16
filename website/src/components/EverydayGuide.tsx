"use client";

import { useRef } from "react";
import { motion, useInView, useScroll, useSpring, useTransform } from "framer-motion";
import {
  CalendarClock,
  ShieldCheck,
  Smartphone,
  Sprout,
  Wifi,
} from "lucide-react";
import { AGRI_EASE, AGRI_SPRING } from "@/lib/motion";

const GUIDE_ROWS = [
  {
    num: "01",
    title: "Cocok di HP Android biasa",
    desc: "Ringan dipakai di ponsel harian yang sudah dimiliki, tidak perlu mengganti ponsel baru.",
    Icon: Smartphone,
  },
  {
    num: "02",
    title: "Jadwal siram berjalan sendiri",
    desc: "Cukup atur jam pagi dan sore sekali, air menyala tepat waktu lalu berhenti otomatis saat selesai.",
    Icon: CalendarClock,
  },
  {
    num: "03",
    title: "Bisa dibuka dari jarak jauh",
    desc: "Sedang di rumah atau bepergian, tanaman tetap bisa disiram asalkan ponsel dan alat terhubung internet.",
    Icon: Wifi,
  },
  {
    num: "04",
    title: "Kabar kondisi yang apa adanya",
    desc: "Aplikasi selalu memberi tahu saat alat menyala, mati, atau belum tersambung tanpa angka perkiraan.",
    Icon: ShieldCheck,
  },
];

function GuideRowItem({ item }: { item: (typeof GUIDE_ROWS)[number] }) {
  const rowRef = useRef<HTMLLIElement>(null);
  const isActive = useInView(rowRef, { amount: 0.55 });
  const RowIcon = item.Icon;

  return (
    <motion.li
      ref={rowRef}
      initial={{ y: 28, opacity: 0 }}
      whileInView={{ y: 0, opacity: 1 }}
      animate={{ x: isActive ? 6 : 0 }}
      whileHover={{ x: 8 }}
      viewport={{ once: false, amount: 0.12 }}
      transition={AGRI_SPRING}
      className={isActive ? "guide-row guide-row--active" : "guide-row"}
    >
      <div className="guide-badge-wrap">
        <motion.span
          animate={{ scale: isActive ? 1.06 : 1 }}
          transition={AGRI_SPRING}
          className="guide-badge num"
        >
          {item.num}
        </motion.span>
        <motion.span
          animate={{
            scale: isActive ? 1.12 : 1,
            rotate: isActive ? -6 : 0,
          }}
          transition={AGRI_SPRING}
          className="guide-icon"
          aria-hidden="true"
        >
          <RowIcon size={15} />
        </motion.span>
      </div>
      <div className="guide-row__body">
        <h3>{item.title}</h3>
        <p className="guide-card__desc">{item.desc}</p>
      </div>
      <motion.span
        aria-hidden="true"
        initial={false}
        animate={{ scaleX: isActive ? 1 : 0 }}
        transition={{ duration: 0.4, ease: AGRI_EASE }}
        className="guide-row__accent"
      />
    </motion.li>
  );
}

export function EverydayGuide() {
  const listWrapRef = useRef<HTMLDivElement>(null);
  const { scrollYProgress } = useScroll({
    target: listWrapRef,
    offset: ["start 0.8", "end 0.65"],
  });
  const stemScaleY = useSpring(scrollYProgress, {
    stiffness: 160,
    damping: 26,
  });
  const dotTop = useTransform(stemScaleY, [0, 1], ["0%", "100%"]);

  return (
    <section id="alur" className="guide-section">
      <div className="container guide-split">
        <div className="guide-sticky">
          <div className="section-head-app">
            <motion.div
              initial={{ scale: 0.7, rotate: 12, opacity: 0 }}
              whileInView={{ scale: 1, rotate: 0, opacity: 1 }}
              whileHover={{ rotate: -10, scale: 1.08 }}
              viewport={{ once: false, amount: 0.12 }}
              transition={AGRI_SPRING}
              className="section-icon-box"
              aria-hidden="true"
            >
              <Sprout size={20} />
            </motion.div>
            <div className="section-head-copy">
              <motion.h2
                initial={{ opacity: 0, y: 24 }}
                whileInView={{ opacity: 1, y: 0 }}
                viewport={{ once: false, amount: 0.12 }}
                transition={{ duration: 0.55, ease: AGRI_EASE }}
              >
                Dibuat ringan untuk dipakai setiap hari.
              </motion.h2>
              <motion.p
                initial={{ opacity: 0, y: 18 }}
                whileInView={{ opacity: 1, y: 0 }}
                viewport={{ once: false, amount: 0.12 }}
                transition={{ duration: 0.55, delay: 0.08, ease: AGRI_EASE }}
                className="lead"
              >
                Seluruh menu dirancang sederhana supaya langsung paham sejak
                pertama kali membuka aplikasi.
              </motion.p>
            </div>
          </div>
        </div>

        <div ref={listWrapRef} className="guide-list-wrap">
          <div aria-hidden="true" className="guide-rail">
            <motion.div
              style={{ scaleY: stemScaleY }}
              className="guide-rail__fill"
            />
            <motion.span style={{ top: dotTop }} className="guide-rail__dot" />
          </div>

          <ul className="guide-list">
            {GUIDE_ROWS.map((item) => (
              <GuideRowItem key={item.title} item={item} />
            ))}
          </ul>
        </div>
      </div>
    </section>
  );
}
