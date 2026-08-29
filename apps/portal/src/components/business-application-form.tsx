'use client';

import { useState } from 'react';

export function BusinessApplicationForm() {
  const [submitted, setSubmitted] = useState(false);

  function submitApplication(event: React.FormEvent<HTMLFormElement>) {
    event.preventDefault();
    setSubmitted(true);
    event.currentTarget.reset();
  }

  return (
    <form className="auth-form-card" onSubmit={submitApplication}>
      <p className="eyebrow">İşletme başvurusu</p>
      <h2>CarGo ağına katılın</h2>
      <p>Bu staging formu alanları doğrular; production gönderimi güvenli API ve object storage gerektirir.</p>
      {submitted && (
        <div className="form-success" role="status">
          Başvuru taslağı doğrulandı: Onay Bekliyor. Production API bağlı olmadığı için veri gönderilmedi.
        </div>
      )}
      <div className="form-section">
        <SimpleField label="Firma adı" name="companyName" />
        <SimpleField label="Yetkili adı" name="contactName" />
        <SimpleField label="Telefon" name="phone" type="tel" />
        <SimpleField label="E-posta" name="email" type="email" />
        <SimpleField label="Vergi no" name="taxNumber" />
        <SimpleField label="Vergi dairesi" name="taxOffice" />
        <SimpleField label="Şirket adresi" name="address" />
        <SimpleField label="IBAN" name="iban" />
        <label className="form-field full">
          <span>Şirket evrakları</span>
          <input accept=".pdf,image/jpeg,image/png" name="documents" type="file" multiple required />
          <small className="form-helper">PDF, JPEG veya PNG · production’da private bucket</small>
        </label>
      </div>
      <button className="button button-primary" type="submit">Başvuru taslağını doğrula</button>
    </form>
  );
}

function SimpleField({
  label,
  name,
  type = 'text',
}: {
  label: string;
  name: string;
  type?: React.HTMLInputTypeAttribute;
}) {
  return (
    <label className="form-field">
      <span>{label}</span>
      <input name={name} type={type} required />
    </label>
  );
}
