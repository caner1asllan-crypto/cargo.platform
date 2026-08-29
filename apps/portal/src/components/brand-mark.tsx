import Image from 'next/image';
import Link from 'next/link';

export function BrandMark({ compact = false }: { compact?: boolean }) {
  return (
    <Link className="brand-mark" href="/" aria-label="CarGo ana sayfa">
      <span className="brand-logo-frame">
        <Image
          src="/cargo_logo.png"
          alt=""
          width={compact ? 74 : 92}
          height={compact ? 42 : 52}
          priority
        />
      </span>
      {!compact && (
        <span>
          <strong>CarGo</strong>
          <small>Mobility Platform</small>
        </span>
      )}
    </Link>
  );
}
