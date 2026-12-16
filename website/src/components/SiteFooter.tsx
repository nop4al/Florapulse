"use client";

import { motion } from "framer-motion";
import { ArrowUp } from "lucide-react";
import { AGRI_EASE, AGRI_TACTILE } from "@/lib/motion";

export function SiteFooter() {
  return (
    <footer className="site-footer">
      <motion.div
        initial={{ opacity: 0, y: 18 }}
        whileInView={{ opacity: 1, y: 0 }}
        viewport={{ once: false, amount: "some" }}
        transition={{ duration: 0.5, ease: AGRI_EASE }}
        className="container site-footer__inner"
      >
        <div className="brand-link">
          <img
            src="/images/logo.png"
            alt="Logo FloraPulse"
            width={24}
            height={24}
          />
          <div>
            <p className="brand-name">FloraPulse</p>
            <p className="zone-meta">
              Aplikasi kontrol dan jadwal penyiraman kebun dari HP.
            </p>
          </div>
        </div>

        <nav aria-label="Tautan bawah halaman" className="site-footer__links">
          <a href="#manfaat" className="nav-link">
            Manfaat
          </a>
          <a href="#tampilan" className="nav-link">
            Tampilan aplikasi
          </a>
          <a href="#unduh" className="nav-link">
            Unduh APK
          </a>
          <motion.a
            href="#top"
            whileHover={{ y: -2 }}
            whileTap={{ scale: 0.97 }}
            transition={AGRI_TACTILE}
            className="footer-top-link"
          >
            <ArrowUp size={15} aria-hidden="true" />
            <span>Ke atas</span>
          </motion.a>
        </nav>
      </motion.div>
    </footer>
  );
}
