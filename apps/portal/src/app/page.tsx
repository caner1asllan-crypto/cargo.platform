import Link from 'next/link';

import { BrandMark } from '@/components/brand-mark';
import { ProviderStatus } from '@/components/provider-status';
import { StatusBadge } from '@/components/status-badge';

const surfaces = [
  {
    title: 'CarGo Customer',
    subtitle: 'Yakındaki araçları bul, rezerve et ve dijital teslim al.',
    detail: 'iOS ve Android · Van pilot bölge · 15 demo araç',
    href: '/login',
    cta: 'Müşteri uygulamasını keşfet',
  },
  {
    title: 'CarGo Business',
    subtitle: 'Filonu, rezervasyonlarını ve gelirini tek merkezden yönet.',
    detail: 'Rent-a-car işletmeleri için responsive operasyon paneli',
    href: '/login?surface=business',
    cta: 'Business giriş',
  },
  {
    title: 'CarGo Admin',
    subtitle: 'Platform, işletme, finans ve güven operasyonunu kontrol et.',
    detail: 'Yetkili CarGo personeli için server-side rol kontrolü',
    href: '/login?surface=admin',
    cta: 'Admin giriş',
  },
] as const;

export default function LandingPage() {
  return (
    <main className="landing">
      <header className="landing-nav">
        <BrandMark />
        <nav aria-label="Ana navigasyon">
          <a href="#platform">Platform</a>
          <a href="#security">Güvenlik</a>
          <Link href="/apply">İşletme Başvurusu</Link>
          <Link className="button button-primary button-small" href="/login">
            Portal Girişi
          </Link>
        </nav>
      </header>

      <section className="hero">
        <div className="hero-copy">
          <StatusBadge tone="brand">Van’da başlayan mobilite ağı</StatusBadge>
          <h1>
            Rent-a-car filolarını
            <span> tek bir güvenilir platformda</span> buluşturuyoruz.
          </h1>
          <p>
            CarGo araç sahibi olmaz. Profesyonel rent-a-car işletmelerinin
            filolarını dijitalleştirir; müşteriye keşif, doğrulama, rezervasyon,
            ödeme ve teslim deneyimi sunar.
          </p>
          <div className="hero-actions">
            <Link className="button button-primary" href="/login">
              Platformu İncele
            </Link>
            <a className="button button-secondary" href="#platform">
              Nasıl çalışır?
            </a>
          </div>
          <div className="trust-line">
            <span>✓ Tenant izolasyonu</span>
            <span>✓ Atomik rezervasyon</span>
            <span>✓ Provider bağımsız telematik</span>
          </div>
        </div>
        <div className="hero-visual" aria-label="CarGo operasyon özeti">
          <div className="hero-glow" />
          <article className="vehicle-spotlight">
            <div className="vehicle-silhouette">
              <span>CarGo.</span>
            </div>
            <p>65 CG 001 · Renault Clio</p>
            <strong>Van / İpekyolu</strong>
            <div>
              <StatusBadge tone="success">Müsait</StatusBadge>
              <span>₺229 / saat</span>
            </div>
          </article>
          <article className="floating-stat stat-top">
            <small>Aktif işletme</small>
            <strong>12</strong>
            <span>Güvenli tenant yapısı</span>
          </article>
          <article className="floating-stat stat-bottom">
            <small>Araç kullanılabilirliği</small>
            <strong>%96,4</strong>
            <span>Gerçek zamanlı operasyon</span>
          </article>
        </div>
      </section>

      <section className="surface-section" id="platform">
        <div className="section-heading">
          <p className="eyebrow">Üç ürün, tek platform</p>
          <h2>Müşteri için basit, işletme için operasyonel, CarGo için kontrollü.</h2>
        </div>
        <div className="surface-grid">
          {surfaces.map((surface, index) => (
            <article className="surface-card" key={surface.title}>
              <span className="surface-index">0{index + 1}</span>
              <h3>{surface.title}</h3>
              <p>{surface.subtitle}</p>
              <small>{surface.detail}</small>
              <Link href={surface.href}>{surface.cta} →</Link>
            </article>
          ))}
        </div>
      </section>

      <section className="security-section" id="security">
        <div>
          <p className="eyebrow">Production omurgası</p>
          <h2>Yetki istemcide gösterilir; güvenlik backend’de uygulanır.</h2>
          <p>
            PostgreSQL RLS, append-only audit, idempotency anahtarları, özel
            object storage ve kontrollü rental state machine CarGo’nun veri
            katmanının temelidir.
          </p>
        </div>
        <ProviderStatus />
      </section>

      <footer className="landing-footer">
        <BrandMark compact />
        <p>CarGo Production V1 · Provider entegrasyon durumları açıkça belirtilir.</p>
      </footer>
    </main>
  );
}
