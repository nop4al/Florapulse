"use client";

import { useEffect, useState } from "react";
import { AnimatePresence, motion } from "framer-motion";
import { Menu, X } from "lucide-react";
import { AGRI_EASE, AGRI_SPRING, AGRI_TACTILE } from "@/lib/motion";

const NAV_LINKS = [
  { label: "Manfaat", href: "#manfaat" },
  { label: "Tampilan aplikasi", href: "#tampilan" },
  { label: "Kelebihan", href: "#alur" },
];

export function SiteHeader() {
  const [menuOpen, setMenuOpen] = useState(false);
  const [activeHref, setActiveHref] = useState(NAV_LINKS[0].href);
  const [scrolled, setScrolled] = useState(false);

  useEffect(() => {
    const onScroll = () => {
      setScrolled(window.scrollY > 12);
    };
    onScroll();
    window.addEventListener("scroll", onScroll, { passive: true });
    return () => window.removeEventListener("scroll", onScroll);
  }, []);

  useEffect(() => {
    const ids = NAV_LINKS.map((item) => item.href.replace("#", ""));
    const elements = ids
      .map((id) => document.getElementById(id))
      .filter((el): el is HTMLElement => el !== null);
    if (!elements.length) return;

    const observer = new IntersectionObserver(
      (entries) => {
        for (const entry of entries) {
          if (entry.isIntersecting) {
            setActiveHref(`#${entry.target.id}`);
            break;
          }
        }
      },
      { rootMargin: "-35% 0px -45% 0px", threshold: 0.01 }
    );

    elements.forEach((el) => observer.observe(el));
    return () => observer.disconnect();
  }, []);

  useEffect(() => {
    if (!menuOpen) return;
    const onKeyDown = (e: KeyboardEvent) => {
      if (e.key === "Escape") {
        setMenuOpen(false);
      }
    };
    window.addEventListener("keydown", onKeyDown);
    return () => window.removeEventListener("keydown", onKeyDown);
  }, [menuOpen]);

  return (
    <motion.header
      initial={{ y: -18, opacity: 0 }}
      animate={{ y: 0, opacity: 1 }}
      transition={{ duration: 0.45, ease: AGRI_EASE }}
      className="site-header"
      data-scrolled={scrolled ? "true" : "false"}
    >
      <div className="container site-header__inner">
        <motion.a
          href="#top"
          className="brand-link"
          whileHover={{ x: 2 }}
          whileTap={{ scale: 0.97 }}
          transition={AGRI_TACTILE}
        >
          <motion.img
            src="/images/logo.png"
            alt="Logo FloraPulse"
            width={30}
            height={30}
            whileHover={{ rotate: -8, scale: 1.08 }}
            transition={AGRI_SPRING}
          />
          <span className="brand-name">FloraPulse</span>
        </motion.a>

        <nav aria-label="Navigasi utama" className="nav-desktop">
          {NAV_LINKS.map((item) => {
            const isActive = activeHref === item.href;
            return (
              <a
                key={item.href}
                href={item.href}
                onClick={() => setActiveHref(item.href)}
                onMouseEnter={() => setActiveHref(item.href)}
                aria-current={isActive ? "true" : undefined}
                className={isActive ? "nav-link nav-link--active" : "nav-link"}
              >
                <span className="nav-link__text">{item.label}</span>
                {isActive && (
                  <motion.span
                    layoutId="florapulse-nav-underline"
                    aria-hidden="true"
                    className="nav-underline"
                    transition={AGRI_SPRING}
                  />
                )}
              </a>
            );
          })}
          <motion.a
            href="#unduh"
            whileHover={{ y: -2, scale: 1.03 }}
            whileTap={{ scale: 0.96 }}
            transition={AGRI_TACTILE}
            className="btn btn--primary"
          >
            Unduh APK
          </motion.a>
        </nav>

        <button
          type="button"
          aria-expanded={menuOpen}
          aria-controls="mobile-nav-panel"
          aria-label={menuOpen ? "Tutup menu" : "Buka menu"}
          onClick={() => setMenuOpen((prev) => !prev)}
          className="menu-toggle"
        >
          {menuOpen ? (
            <X size={20} aria-hidden="true" />
          ) : (
            <Menu size={20} aria-hidden="true" />
          )}
        </button>
      </div>

      <AnimatePresence>
        {menuOpen && (
          <motion.nav
            id="mobile-nav-panel"
            aria-label="Navigasi seluler"
            initial={{ opacity: 0, y: -8 }}
            animate={{ opacity: 1, y: 0 }}
            exit={{ opacity: 0, y: -6 }}
            transition={{ duration: 0.2, ease: AGRI_EASE }}
            className="mobile-nav"
          >
            <div className="container">
              <ul className="mobile-nav__list">
                {NAV_LINKS.map((item) => (
                  <li key={item.href}>
                    <a
                      href={item.href}
                      onClick={() => {
                        setActiveHref(item.href);
                        setMenuOpen(false);
                      }}
                      className="mobile-nav__link"
                    >
                      {item.label}
                    </a>
                  </li>
                ))}
              </ul>
              <div className="mobile-nav__cta">
                <a
                  href="#unduh"
                  onClick={() => setMenuOpen(false)}
                  className="btn btn--primary btn--full"
                >
                  Unduh APK
                </a>
              </div>
            </div>
          </motion.nav>
        )}
      </AnimatePresence>
    </motion.header>
  );
}
