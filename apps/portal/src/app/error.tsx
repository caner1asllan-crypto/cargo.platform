'use client';

export default function ErrorPage({
  reset,
}: {
  error: Error & { digest?: string };
  reset: () => void;
}) {
  return (
    <main className="state-page">
      <div className="state-icon">!</div>
      <p className="eyebrow">Beklenmeyen hata</p>
      <h1>Portal verisi yüklenemedi.</h1>
      <p>Bağlantıyı kontrol edip işlemi güvenli biçimde tekrar deneyin.</p>
      <button className="button button-primary" onClick={reset} type="button">
        Tekrar dene
      </button>
    </main>
  );
}
