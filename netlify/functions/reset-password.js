// Réinitialisation du mot de passe par numéro (sans SMS). Variables Netlify requises :
// SUPABASE_URL et SUPABASE_SERVICE_ROLE_KEY. Les comptes administrateurs sont refusés.
const reply = (s, m) => ({ statusCode: s, headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ message: m }) });
exports.handler = async (e) => {
  if (e.httpMethod !== 'POST') return reply(405, 'Méthode non autorisée');
  try {
    const { phone, password } = JSON.parse(e.body || '{}');
    if (!/^\d{8,15}$/.test(phone || '') || !password || password.length < 6) return reply(400, 'Données invalides');
    const U = process.env.SUPABASE_URL, K = process.env.SUPABASE_SERVICE_ROLE_KEY;
    const H = { apikey: K, Authorization: 'Bearer ' + K, 'Content-Type': 'application/json' };
    const r = await fetch(`${U}/rest/v1/profiles?phone=eq.${phone}&select=id,role`, { headers: H });
    const p = await r.json();
    if (!Array.isArray(p) || !p.length) return reply(404, 'Aucun compte avec ce numéro.');
    if (p[0].role === 'admin') return reply(403, 'Réinitialisation indisponible pour ce compte.');
    const x = await fetch(`${U}/auth/v1/admin/users/${p[0].id}`, { method: 'PUT', headers: H, body: JSON.stringify({ password }) });
    return x.ok ? reply(200, 'ok') : reply(500, 'Échec de la mise à jour.');
  } catch (err) { return reply(500, 'Erreur serveur'); }
};
