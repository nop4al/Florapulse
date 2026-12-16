"use client";

import { useEffect } from "react";
import { AnimatePresence, motion } from "framer-motion";
import { X } from "lucide-react";
import { AGRI_EASE } from "@/lib/motion";

interface SetupGuideModalProps {
  open: boolean;
  onClose: () => void;
}

const GUIDE_STEPS = [
  {
    title: "1. Pasang aplikasi di HP Android",
    detail:
      "Unduh aplikasi FloraPulse dari tombol di halaman ini, lalu pasang di ponsel Anda.",
  },
  {
    title: "2. Nyalakan alat penyiram di kebun",
    detail:
      "Pastikan alat penyiram di kebun sudah menyala dan terhubung ke internet.",
  },
  {
    title: "3. Sambungkan lewat menu Pengaturan",
    detail:
      "Buka menu Pengaturan di aplikasi, masukkan kode alat yang tertera pada kotak kebun, lalu tekan sambungkan.",
  },
];

export function SetupGuideModal({ open, onClose }: SetupGuideModalProps) {
  useEffect(() => {
    if (!open) return;
    const onKeyDown = (e: KeyboardEvent) => {
      if (e.key === "Escape") {
        onClose();
      }
    };
    window.addEventListener("keydown", onKeyDown);
    return () => window.removeEventListener("keydown", onKeyDown);
  }, [open, onClose]);

  return (
    <AnimatePresence>
      {open && (
        <motion.div
          initial={{ opacity: 0 }}
          animate={{ opacity: 1 }}
          exit={{ opacity: 0 }}
          transition={{ duration: 0.18 }}
          className="modal-backdrop"
          onClick={onClose}
        >
          <motion.div
            role="dialog"
            aria-modal="true"
            aria-labelledby="setup-guide-title"
            initial={{ opacity: 0.9, y: 12, scale: 0.98 }}
            animate={{ opacity: 1, y: 0, scale: 1 }}
            exit={{ opacity: 0, y: 8, scale: 0.98 }}
            transition={{ duration: 0.24, ease: AGRI_EASE }}
            onClick={(e) => e.stopPropagation()}
            className="modal-sheet"
          >
            <div className="modal-header">
              <div>
                <h3 id="setup-guide-title">Cara memasang alat dan aplikasi</h3>
                <p className="zone-meta">
                  Tiga langkah singkat agar FloraPulse siap dipakai di kebun.
                </p>
              </div>
              <button
                type="button"
                aria-label="Tutup panduan"
                onClick={onClose}
                className="menu-toggle"
              >
                <X size={20} aria-hidden="true" />
              </button>
            </div>

            <ol className="modal-steps">
              {GUIDE_STEPS.map((step, idx) => (
                <motion.li
                  key={step.title}
                  initial={{ opacity: 0, y: 10 }}
                  animate={{ opacity: 1, y: 0 }}
                  transition={{
                    duration: 0.28,
                    delay: 0.06 + idx * 0.06,
                    ease: AGRI_EASE,
                  }}
                  className="modal-step"
                >
                  <strong className="modal-step__title">{step.title}</strong>
                  <p className="modal-step__desc">{step.detail}</p>
                </motion.li>
              ))}
            </ol>

            <div className="modal-footer">
              <button
                type="button"
                onClick={onClose}
                className="btn btn--primary"
              >
                Tutup panduan
              </button>
            </div>
          </motion.div>
        </motion.div>
      )}
    </AnimatePresence>
  );
}
