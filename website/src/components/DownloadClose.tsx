"use client";

import { useEffect, useRef, useState } from "react";
import { motion, useScroll, useTransform } from "framer-motion";
import { BookOpen, Download } from "lucide-react";
import { SetupGuideModal } from "@/components/SetupGuideModal";
import { AGRI_EASE, AGRI_TACTILE, MagneticWrap } from "@/lib/motion";

const GITHUB_LATEST_API =
  "https://api.github.com/repos/nop4al/Florapulse/releases/latest";
const FALLBACK_APK_URL =
  "https://github.com/nop4al/Florapulse/releases/download/v1.0.0/Florapulse-v1.0.0.apk";
const FALLBACK_VERSION = "v1.0.0";

export function DownloadClose() {
  const sectionRef = useRef<HTMLElement>(null);
  const [guideOpen, setGuideOpen] = useState(false);
  const [ctaHover, setCtaHover] = useState(false);
  const [apkUrl, setApkUrl] = useState(FALLBACK_APK_URL);
  const [versionTag, setVersionTag] = useState(FALLBACK_VERSION);

  useEffect(() => {
    const controller = new AbortController();

    async function loadLatestRelease() {
      try {
        const res = await fetch(GITHUB_LATEST_API, {
          headers: { Accept: "application/vnd.github+json" },
          signal: controller.signal,
        });
        if (!res.ok) return;

        const data = (await res.json()) as {
          tag_name?: string;
          assets?: { name?: string; browser_download_url?: string }[];
        };
        const apkAsset = data.assets?.find(
          (asset) =>
            asset.name?.toLowerCase().endsWith(".apk") &&
            Boolean(asset.browser_download_url)
        );

        if (apkAsset?.browser_download_url) {
          setApkUrl(apkAsset.browser_download_url);
        }
        if (data.tag_name) {
          setVersionTag(data.tag_name);
        }
      } catch {
        // Tetap gunakan URL fallback v1.0.0 saat offline atau dibatasi rate limit
      }
    }

    loadLatestRelease();
    return () => controller.abort();
  }, []);

  const { scrollYProgress } = useScroll({
    target: sectionRef,
    offset: ["start end", "end start"],
  });
  const topoRotate = useTransform(scrollYProgress, [0, 1], [-8, 12]);
  const topoScale = useTransform(
    scrollYProgress,
    [0, 0.5, 1],
    [0.94, 1.04, 1.08]
  );

  return (
    <>
      <section ref={sectionRef} id="unduh" className="close-section">
        <div className="container">
          <div className="band-forest__card">
            <span aria-hidden="true" className="band-forest__grid" />
            <div
              aria-hidden="true"
              className={
                ctaHover ? "ripple-layer ripple-layer--hot" : "ripple-layer"
              }
            >
          <span aria-hidden="true" className="topo-aura" />
          <motion.svg
            viewBox="0 0 380 380"
            width={380}
            height={380}
            style={{ rotate: topoRotate, scale: topoScale }}
            className="topo-rings-svg"
          >
            <g className="topo-orbit-reverse">
              <circle
                cx="190"
                cy="190"
                r="168"
                strokeDasharray="6 14"
                className="topo-ring topo-ring--dashed"
              />
            </g>
            <circle cx="190" cy="190" r="68" className="topo-ring" />
            <circle cx="190" cy="190" r="68" className="topo-pulse-circle" />
            <g className="topo-orbit">
              <circle
                cx="190"
                cy="190"
                r="118"
                strokeDasharray="10 8"
                className="topo-ring topo-ring--dashed"
              />
              <circle cx="190" cy="72" r="4.5" className="topo-bead" />
              <circle
                cx="308"
                cy="190"
                r="4"
                className="topo-bead topo-bead--delay"
              />
              <circle
                cx="96"
                cy="258"
                r="4.5"
                className="topo-bead topo-bead--delay-2"
              />
            </g>
          </motion.svg>
          <motion.span
            initial={{ scale: 0.85, opacity: 0.18 }}
            whileInView={{ scale: 1.04, opacity: 0.28 }}
            animate={
              ctaHover
                ? { scale: 1.16, opacity: 0.42 }
                : { scale: 1.04, opacity: 0.24 }
            }
            viewport={{ once: true, amount: "some" }}
            transition={{ duration: 0.45, ease: AGRI_EASE }}
            className="ripple-ring ripple-ring--inner"
          />
          <motion.span
            initial={{ scale: 0.88, opacity: 0.12 }}
            whileInView={{ scale: 1.12, opacity: 0.2 }}
            animate={
              ctaHover
                ? { scale: 1.24, opacity: 0.34 }
                : { scale: 1.12, opacity: 0.18 }
            }
            viewport={{ once: true, amount: "some" }}
            transition={{ duration: 0.55, delay: 0.04, ease: AGRI_EASE }}
            className="ripple-ring ripple-ring--outer"
          />
        </div>

        <motion.div
          initial={{ y: 18, opacity: 0.92 }}
          whileInView={{ y: 0, opacity: 1 }}
          viewport={{ once: true, amount: "some" }}
          transition={{ duration: 0.5, ease: AGRI_EASE }}
          className="band-forest__inner"
        >
          <div className="hero-copy">
            <motion.h2
              initial={{ y: 20, opacity: 0.9 }}
              whileInView={{ y: 0, opacity: 1 }}
              viewport={{ once: true, amount: "some" }}
              transition={{ duration: 0.55, ease: AGRI_EASE }}
            >
              Mulai siram kebun lebih tenang setiap hari.
            </motion.h2>
            <p className="lead">
              Unduh aplikasi FloraPulse ({versionTag}) untuk Android, lalu
              sambungkan dengan alat di kebun.
            </p>
          </div>

          <div className="hero-actions">
            <MagneticWrap>
              <motion.a
                href={apkUrl}
                rel="noopener noreferrer"
                onHoverStart={() => setCtaHover(true)}
                onHoverEnd={() => setCtaHover(false)}
                whileHover={{ y: -2, scale: 1.02 }}
                whileTap={{ scale: 0.96 }}
                transition={AGRI_TACTILE}
                className="btn btn--close-primary"
              >
                <span aria-hidden="true" className="btn-sheen" />
                <motion.span
                  aria-hidden="true"
                  animate={ctaHover ? { y: [0, 2, 0] } : { y: 0 }}
                  transition={{ duration: 0.4 }}
                >
                  <Download size={16} />
                </motion.span>
                <span>Unduh aplikasi Android</span>
              </motion.a>
            </MagneticWrap>

            <motion.button
              type="button"
              whileHover={{ y: -2, scale: 1.02 }}
              whileTap={{ scale: 0.97 }}
              transition={AGRI_TACTILE}
              onClick={() => setGuideOpen(true)}
              className="btn btn--close-secondary"
            >
              <BookOpen size={16} aria-hidden="true" />
              <span>Cara pasang alat</span>
            </motion.button>
          </div>
        </motion.div>
          </div>
        </div>
      </section>

      <SetupGuideModal open={guideOpen} onClose={() => setGuideOpen(false)} />
    </>
  );
}
