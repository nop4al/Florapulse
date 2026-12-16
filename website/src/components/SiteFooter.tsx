import { ArrowUp } from "lucide-react";

export function SiteFooter() {
  return (
    <footer className="site-footer">
      <div className="container site-footer__inner">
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
          <a href="#top" className="footer-top-link">
            <ArrowUp size={15} aria-hidden="true" />
            <span>Ke atas</span>
          </a>
        </nav>
      </div>
    </footer>
  );
}
