import Link from 'next/link';

import { BrandMark } from '@/components/brand-mark';
import { StatusBadge } from '@/components/status-badge';

import { createDemoSession } from './actions';

type LoginPageProps = {
  searchParams: Promise<{
    error?: string;
    reason?: string;
    surface?: string;
  }>;
};

const messages: Record<string, string> = {
  'provider-required':
    'Production authentication için Supabase/Auth sağlayıcısı bağlanmalıdır.',
  'invalid-role': 'Bu demo rolü desteklenmiyor.',
  'session-config': 'Portal session secret yapılandırılmamış.',
};

export default async function LoginPage({ searchParams }: LoginPageProps) {
  const params = await searchParams;
  const error = params.error ? messages[params.error] : null;
  return (
    <main className="auth-page">
      <section className="auth-brand-panel">
        <BrandMark />
        <div>
          <StatusBadge tone="brand">Güvenli portal erişimi</StatusBadge>
          <h1>Operasyonun doğru yüzeyine devam edin.</h1>
          <p>
            Business ve Admin oturumları ayrıdır. Yetki kontrolleri yalnız
            arayüzde değil, backend ve PostgreSQL RLS katmanında uygulanır.
          </p>
        </div>
        <small>TLS · HttpOnly session · kısa ömür · rol ve tenant kontrolü</small>
      </section>
      <section className="auth-form-panel">
        <Link className="back-link" href="/">
          ← Ana sayfa
        </Link>
        <div className="auth-form-card">
          <p className="eyebrow">Demo / staging</p>
          <h2>CarGo Portal</h2>
          <p>
            Gerçek Auth hesabı bağlı değilse yalnız açıkça etkinleştirilen demo
            oturumları kullanılabilir.
          </p>
          {(error || params.reason) && (
            <div className="inline-alert" role="alert">
              {error ?? 'Devam etmek için güvenli bir oturum açın.'}
            </div>
          )}
          <form action={createDemoSession}>
            <button
              className="login-choice"
              name="role"
              type="submit"
              value="businessOwner"
            >
              <span className="choice-icon">B</span>
              <span>
                <strong>CarGo Business</strong>
                <small>Van Premium Rent a Car · İşletme Sahibi</small>
              </span>
              <span>→</span>
            </button>
            <button
              className="login-choice"
              name="role"
              type="submit"
              value="cargoAdmin"
            >
              <span className="choice-icon admin-choice">A</span>
              <span>
                <strong>CarGo Admin</strong>
                <small>Merkezi yönetim · cargoAdmin</small>
              </span>
              <span>→</span>
            </button>
          </form>
          <small className="auth-note">
            Demo oturumu yalnız CARGO_PORTAL_DEMO_MODE=true iken açılır.
            Production’da gerçek Auth/KYC sağlayıcısı gerekir.
          </small>
        </div>
      </section>
    </main>
  );
}
