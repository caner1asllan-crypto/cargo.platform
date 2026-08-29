import {
  createClient,
  type SupabaseClient,
  type User,
} from 'npm:@supabase/supabase-js@2';

function requiredEnvironment(name: string): string {
  const value = Deno.env.get(name)?.trim();
  if (!value) throw new Error(name + ' is required.');
  return value;
}

export function serviceClient(): SupabaseClient {
  return createClient(
    requiredEnvironment('SUPABASE_URL'),
    requiredEnvironment('SUPABASE_SERVICE_ROLE_KEY'),
    { auth: { persistSession: false, autoRefreshToken: false } },
  );
}

export function userClient(request: Request): SupabaseClient {
  const authorization = request.headers.get('authorization')?.trim();
  if (!authorization?.startsWith('Bearer ')) {
    throw new AuthenticationError();
  }
  return createClient(
    requiredEnvironment('SUPABASE_URL'),
    requiredEnvironment('SUPABASE_ANON_KEY'),
    {
      global: { headers: { Authorization: authorization } },
      auth: { persistSession: false, autoRefreshToken: false },
    },
  );
}

export async function authenticatedUser(
  client: SupabaseClient,
): Promise<User> {
  const { data, error } = await client.auth.getUser();
  if (error || !data.user) throw new AuthenticationError();
  return data.user;
}

export class AuthenticationError extends Error {
  constructor() {
    super('Authentication required.');
    this.name = 'AuthenticationError';
  }
}
