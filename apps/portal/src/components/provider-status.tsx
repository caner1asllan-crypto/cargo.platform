import { StatusBadge } from './status-badge';

const providers = [
  { label: 'Customer uygulaması', status: 'Mock', tone: 'brand' },
  { label: 'Business / Admin portal', status: 'Mock', tone: 'brand' },
  { label: 'PostgreSQL şeması', status: 'Ready to provision', tone: 'success' },
  { label: 'Ödeme sağlayıcısı', status: 'Requires provider', tone: 'warning' },
  { label: 'KYC sağlayıcısı', status: 'Requires provider', tone: 'warning' },
  { label: 'GPS ve keyless', status: 'Requires provider', tone: 'warning' },
] as const;

export function ProviderStatus() {
  return (
    <section className="provider-strip" aria-label="Entegrasyon durumları">
      {providers.map((provider) => (
        <div key={provider.label}>
          <span>{provider.label}</span>
          <StatusBadge tone={provider.tone}>{provider.status}</StatusBadge>
        </div>
      ))}
    </section>
  );
}
