import Link from 'next/link';

import { BrandMark } from '@/components/brand-mark';
import { BusinessApplicationForm } from '@/components/business-application-form';

export default function BusinessApplicationPage() {
  return (
    <main className="auth-page">
      <section className="auth-brand-panel">
        <BrandMark />
        <div>
          <p className="eyebrow">CarGo Business</p>
          <h1>Filonuzu dijital mobilite ağına taşıyın.</h1>
          <p>
            Başvuru sonrası işletmeniz “Onay Bekliyor” durumuna alınır. CarGo
            Admin onayı olmadan araç yayınlanamaz.
          </p>
        </div>
        <small>Tenant izolasyonu · kontrollü belge erişimi · audit kayıtları</small>
      </section>
      <section className="auth-form-panel">
        <Link className="back-link" href="/">← Ana sayfa</Link>
        <BusinessApplicationForm />
      </section>
    </main>
  );
}
