"use client";

import { useRef } from "react";
import { motion, useInView, useScroll, useSpring } from "framer-motion";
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
      initial={{ y: 18, opacity: 0.92 }}
      whileInView={{ y: 0, opacity: 1 }}
      animate={{ x: isActive ? 6 : 0 }}
      whileHover={{ x: 8 }}
      viewport={{ once: true, amount: "some" }}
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
        <span className="guide-icon" aria-hidden="true">
          <RowIcon size={15} />
        </span>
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

  return (
    <section id="alur" className="guide-section">
      <div className="container guide-split">
        <div className="guide-sticky">
          <div className="section-head-app">
            <motion.div
              whileHover={{ rotate: -10, scale: 1.08 }}
              transition={AGRI_SPRING}
              className="section-icon-box"
              aria-hidden="true"
            >
              <Sprout size={20} />
            </motion.div>
            <div className="section-head-copy">
              <h2>Dibuat ringan untuk dipakai setiap hari.</h2>
              <p className="lead">
                Seluruh menu dirancang sederhana supaya langsung paham sejak
                pertama kali membuka aplikasi.
              </p>
            </div>
          </div>
        </div>

        <div ref={listWrapRef} className="guide-list-wrap">
          <div aria-hidden="true" className="guide-rail">
            <motion.div
              style={{ scaleY: stemScaleY }}
              className="guide-rail__fill"
            />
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
