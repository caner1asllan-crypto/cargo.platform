import type {
  AvailabilityDayDTO,
  AvailabilityStatus,
} from '@/lib/data/rental-engine-types';

import { StatusBadge } from './status-badge';

const statusLabels: Record<AvailabilityStatus, string> = {
  AVAILABLE: 'Müsait',
  RESERVED: 'Rezerve',
  IN_USE: 'Kullanımda',
  MAINTENANCE: 'Bakım',
  BUSINESS_BLOCK: 'Firma bloğu',
  OFFLINE: 'Çevrimdışı',
};

function toneForStatus(status: AvailabilityStatus) {
  if (status === 'AVAILABLE') return 'success' as const;
  if (status === 'RESERVED' || status === 'BUSINESS_BLOCK') {
    return 'warning' as const;
  }
  if (status === 'MAINTENANCE' || status === 'OFFLINE') {
    return 'danger' as const;
  }
  return 'neutral' as const;
}

function AvailabilitySlot({
  slot,
}: {
  slot: AvailabilityDayDTO['slots'][number];
}) {
  return (
    <article className={`availability-slot slot-${slot.status.toLowerCase()}`}>
      <StatusBadge tone={toneForStatus(slot.status)}>
        {statusLabels[slot.status]}
      </StatusBadge>
      <strong>
        {slot.startLabel}
        {slot.endLabel ? ` → ${slot.endLabel}` : ''}
      </strong>
      <small>{slot.note}</small>
    </article>
  );
}

export function AvailabilityCalendar({
  days,
}: {
  days: readonly AvailabilityDayDTO[];
}) {
  return (
    <>
      <section className="availability-calendar" aria-label="Haftalık müsaitlik">
        {days.map((day) => (
          <article className="availability-day" key={day.isoDate}>
            <header>
              <span>{day.weekday}</span>
              <time dateTime={day.isoDate}>{day.dayLabel}</time>
            </header>
            <div>
              {day.slots.map((slot) => (
                <AvailabilitySlot key={slot.id} slot={slot} />
              ))}
            </div>
          </article>
        ))}
      </section>

      <section className="availability-agenda" aria-label="Müsaitlik gündemi">
        {days.map((day) => (
          <article className="agenda-day" key={day.isoDate}>
            <header>
              <time dateTime={day.isoDate}>{day.dayLabel}</time>
              <span>{day.weekday}</span>
            </header>
            <div>
              {day.slots.map((slot) => (
                <AvailabilitySlot key={slot.id} slot={slot} />
              ))}
            </div>
          </article>
        ))}
      </section>
    </>
  );
}
