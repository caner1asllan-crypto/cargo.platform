import Link from 'next/link';

export default function NotFound() {
  return (
    <main className="state-page">
      <div className="state-icon">404</div>
      <p className="eyebrow">Sayfa bulunamadı</p>
      <h1>Aradığınız operasyon ekranı mevcut değil.</h1>
      <Link className="button button-primary" href="/">
        CarGo ana sayfaya dön
      </Link>
    </main>
  );
}
