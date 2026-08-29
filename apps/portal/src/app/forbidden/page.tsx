import Link from 'next/link';

export default function ForbiddenPage() {
  return (
    <main className="state-page">
      <div className="state-icon">!</div>
      <p className="eyebrow">403 · Yetkisiz işlem</p>
      <h1>Bu çalışma alanına erişiminiz yok.</h1>
      <p>Oturum rolünüz istenen kaynak için yeterli değil.</p>
      <Link className="button button-primary" href="/login">
        Farklı hesapla giriş yap
      </Link>
    </main>
  );
}
