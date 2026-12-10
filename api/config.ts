import { applyCorsAndSecurityHeaders } from './_lib/httpHelpers.js';
import type { ApiRequest, ApiResponse } from './_lib/types.js';

export default function handler(req: ApiRequest, res: ApiResponse): void {
  if (applyCorsAndSecurityHeaders(req, res)) {
    return;
  }

  if (req.method !== 'GET') {
    res.status(405).json({ error: 'Method not allowed. Use GET.' });

    return;
  }

  const supabaseUrl = (process.env.SUPABASE_URL || '').trim().replace(/\/+$/, '');
  const supabaseAnonKey = (process.env.SUPABASE_ANON_KEY || '').trim();
  const cloudSyncEnabled = Boolean(supabaseUrl && supabaseAnonKey);

  res.status(200).json({
    appVersion: '2.0.0-dev',
    cloudSyncEnabled,
    supabaseUrl: cloudSyncEnabled ? supabaseUrl : '',
    supabaseAnonKey: cloudSyncEnabled ? supabaseAnonKey : '',
  });
}
