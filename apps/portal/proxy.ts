import { NextResponse, type NextRequest } from 'next/server';

import { portalSessionCookie } from '@/lib/auth/session-constants';

export function proxy(request: NextRequest): NextResponse {
  if (!request.cookies.has(portalSessionCookie)) {
    return NextResponse.redirect(new URL('/login?reason=session', request.url));
  }
  return NextResponse.next();
}

export const config = {
  matcher: ['/business/:path*', '/admin/:path*'],
};
