// Cooperativo entre navegadores con WebRTC (PeerJS). Quien crea la sala hace de centro; los demás se conectan a él.
(() => {
const $ = i => document.getElementById(i), pan = $('coop'), PRE = 'unmillondechicles-', MAX = 3, ABC = 'ABCDEFGHJKMNPQRSTUVWXYZ23456789';
let peer = null, conns = new Map(), rol = '', cod = '', cola = [], intento = 0;
const est = t => { $('cest').textContent = t; };
const mete = (de, x) => { if (cola.length < 6000) cola.push([de, x]); };
const nombre = () => { const n = $('cnom').value.trim().slice(0, 14) || 'Colega'; try { localStorage.setItem('chicles_nombre', n); } catch (e) {} return n; };
try { $('cnom').value = localStorage.getItem('chicles_nombre') || ''; } catch (e) {}
const vista = () => { $('c0').style.display = rol ? 'none' : ''; $('c1').style.display = rol ? '' : 'none'; $('cver').textContent = cod;
  $('cexp').textContent = rol === 'host' ? 'Deja el juego abierto: la partida vive en tu navegador.' : 'Estás dentro. El dinero y la fábrica son de todos.'; };
const cierra = () => { pan.style.display = 'none'; document.getElementById('canvas').focus(); };
const fallo = e => ({ 'peer-unavailable': 'Esa sala no existe o ya se ha cerrado.', 'browser-incompatible': 'Este navegador no puede jugar en cooperativo.', 'network': 'No hay conexión con el servidor de salas. Prueba otra vez.', 'server-error': 'El servidor de salas no responde. Prueba en un rato.' }[e && e.type] || 'No se ha podido conectar. Si estás dentro de Claude, abre la web del juego.');
function para(msg) { intento++; const p = peer, r = rol; peer = null; rol = ''; cod = ''; conns.clear(); if (p) try { p.destroy(); } catch (e) {} if (r) mete('_', { e: 'end' }); vista(); est(msg || ''); }
function nueva(id) { return new Peer(id, Object.assign({ debug: 0 }, window.COOP_SERVIDOR || {})); }
function crear() {
  para(); const yo = intento; est('Abriendo sala…'); const c = Array.from(crypto.getRandomValues(new Uint8Array(5)), x => ABC[x % ABC.length]).join('');
  try { peer = nueva(PRE + c); } catch (e) { return est(fallo(e)); }
  const p = peer, lim = setTimeout(() => { if (yo === intento && !rol) para(fallo()); }, 15000);
  p.on('open', () => { if (yo !== intento) return; clearTimeout(lim); rol = 'host'; cod = c; mete('_', { e: 'host', c }); vista(); est('Sala abierta. Esperando a tu colega.'); });
  p.on('connection', k => {
    k.on('open', () => { if (yo !== intento || conns.size >= MAX) return k.close(); conns.set(k.peer, k); est('Jugadores: ' + (conns.size + 1)); });
    k.on('data', x => { if (yo === intento && conns.has(k.peer) && typeof x === 'string') mete(k.peer, x); });
    const fin = () => { if (yo === intento && conns.get(k.peer) === k) { conns.delete(k.peer); mete('_', { e: 'left', id: k.peer }); est('Jugadores: ' + (conns.size + 1)); } };
    k.on('close', fin); k.on('error', fin); if (k.peerConnection) k.peerConnection.addEventListener('connectionstatechange', () => { if (['failed', 'closed'].includes(k.peerConnection.connectionState)) fin(); });
  });
  p.on('disconnected', () => { if (yo === intento && rol) setTimeout(() => { try { p.reconnect(); } catch (e) {} }, 2000); });
  p.on('error', e => { if (yo === intento && !rol) { clearTimeout(lim); para(fallo(e)); } });
}
function entrar(c) {
  c = c.toUpperCase().replace(/[^A-Z0-9]/g, ''); if (c.length !== 5) return est('El código tiene 5 letras o números.');
  const n = nombre(); para(); const yo = intento; est('Entrando…'); try { peer = nueva(); } catch (e) { return est(fallo(e)); }
  const p = peer, lim = setTimeout(() => { if (yo === intento && !rol) para('No conecta. Puede ser la red: prueba con el mismo wifi o con datos.'); }, 20000);
  p.on('open', () => { const k = p.connect(PRE + c, { reliable: true });
    k.on('open', () => { if (yo !== intento) return; clearTimeout(lim); conns.set('host', k); rol = 'guest'; cod = c; mete('_', { e: 'guest', n }); vista(); est('Conectado.'); setTimeout(cierra, 700); });
    k.on('data', x => { if (yo === intento && typeof x === 'string') mete('host', x); });
    const fin = () => { if (yo === intento) para(rol ? 'Se ha cerrado la sala.' : 'La sala está llena o cerrada.'); };
    k.on('close', fin); if (k.peerConnection) k.peerConnection.addEventListener('connectionstatechange', () => { if (k.peerConnection.connectionState === 'failed') fin(); }); });
  p.on('error', e => { if (yo === intento && !rol) { clearTimeout(lim); para(fallo(e)); } });
}
window.coopSend = (a, x) => { for (const [id, k] of conns) if ((!a || a === id || rol === 'guest') && k.open) try { k.send(x); } catch (e) {} };
window.coopPoll = () => { if (!cola.length) return ''; const x = JSON.stringify(cola); cola = []; return x; };
window.coopLeave = () => para();
window.coopPanel = () => { vista(); pan.style.display = 'grid'; };
const enlace = () => location.origin + location.pathname + '?sala=' + cod;
$('ccrea').onclick = () => { nombre(); crear(); }; $('centra').onclick = () => entrar($('ccod').value); $('csal').onclick = () => para(); $('cx').onclick = cierra;
$('cenl').onclick = async () => { const u = enlace(); if (navigator.share && matchMedia('(pointer: coarse)').matches) { try { await navigator.share({ title: 'Un millón de chicles', text: 'Vente a mi sala: ' + cod, url: u }); return; } catch (e) { if (e.name === 'AbortError') return; } }
  try { await navigator.clipboard.writeText(u); est('Enlace copiado.'); } catch (e) { est(u); } };
for (const t of ['keydown', 'keyup', 'keypress', 'paste']) pan.addEventListener(t, e => { e.stopPropagation(); if (t === 'keydown' && e.key === 'Enter' && e.target.id === 'ccod') entrar($('ccod').value); });
// Enlace de invitación: abre el panel con el código puesto en cuanto carga el juego
const inv = new URLSearchParams(location.search).get('sala');
if (inv) { $('ccod').value = inv.slice(0, 5).toUpperCase(); const t = setInterval(() => { if (!document.getElementById('carga')) { clearInterval(t); window.coopPanel(); est('Te han invitado. Pon tu nombre y dale a Entrar.'); } }, 300); }
// Móvil: pantalla completa y apaisado
window.pantalla = async () => { try { if (!document.fullscreenElement && document.documentElement.requestFullscreen) await document.documentElement.requestFullscreen({ navigationUI: 'hide' }); if (screen.orientation && screen.orientation.lock) await screen.orientation.lock('landscape'); } catch (e) {} };
addEventListener('beforeunload', () => { if (peer) peer.destroy(); });
})();
