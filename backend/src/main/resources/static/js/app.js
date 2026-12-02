/* =====================================================================
   Lenguare — aplicación web (una sola página, rutas con #)
   Consume la API REST del mismo servidor; la sesión va en una cookie.
   ===================================================================== */
'use strict';

const $app = document.getElementById('app');
const estado = { usuario: null, lenguas: null, diccionario: null, categorias: null, pueblos: null };

/* ---------------------------------------------------------------------
   Utilidades
   --------------------------------------------------------------------- */
const ESCAPES = { '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' };
const esc = (s) => String(s ?? '').replace(/[&<>"']/g, (c) => ESCAPES[c]);
const sinTildes = (s) => String(s ?? '').normalize('NFD').replace(/\p{M}/gu, '').toLowerCase();
const num = (n) => (n == null ? '—' : Number(n).toLocaleString('es-CO'));
const fechaHora = (s) => (s ? new Date(s).toLocaleString('es-CO', { dateStyle: 'medium', timeStyle: 'short' }) : '');
const fecha = (s) => (s ? new Date(s + 'T00:00:00').toLocaleDateString('es-CO', { dateStyle: 'long' }) : '');
const iniciales = (n) => String(n || '?').trim().split(/\s+/).slice(0, 2).map((p) => p[0]).join('').toUpperCase();
const ir = (ruta) => { location.hash = ruta; };

/** Llamada a la API. Lanza Error con el mensaje que devuelve el servidor. */
async function api(metodo, url, cuerpo) {
  const opciones = { method: metodo, headers: { Accept: 'application/json' }, credentials: 'same-origin' };
  if (cuerpo !== undefined) {
    opciones.headers['Content-Type'] = 'application/json';
    opciones.body = JSON.stringify(cuerpo);
  }
  const r = await fetch(url, opciones);
  if (r.status === 204) return null;
  const datos = await r.json().catch(() => null);
  if (!r.ok) {
    const e = new Error((datos && datos.mensaje) || `Error ${r.status}`);
    e.status = r.status;
    throw e;
  }
  return datos;
}

let temporizadorAviso;
function aviso(mensaje, esError = false) {
  const el = document.getElementById('aviso');
  el.textContent = mensaje;
  el.className = 'aviso visible' + (esError ? ' error' : '');
  clearTimeout(temporizadorAviso);
  temporizadorAviso = setTimeout(() => { el.className = 'aviso'; }, 3500);
}

function claseRiesgo(nivel) {
  const n = sinTildes(nivel);
  if (n.startsWith('segura')) return 'riesgo--segura';
  if (n.startsWith('vulnerable')) return 'riesgo--vulnerable';
  if (n.startsWith('en peligro')) return 'riesgo--peligro';
  if (n.startsWith('severamente')) return 'riesgo--severo';
  if (n.startsWith('criticamente')) return 'riesgo--critico';
  return 'riesgo--extinta';
}
const htmlRiesgo = (nivel) => `<span class="riesgo ${claseRiesgo(nivel)}">${esc(nivel)}</span>`;
const htmlVitalidad = (v) =>
  `<div class="vitalidad" title="Vitalidad ${v}/100" role="meter" aria-valuemin="0" aria-valuemax="100" aria-valuenow="${v}">
     <span style="width:${Math.max(0, Math.min(100, v))}%; background-size:${v ? (100 / v) * 100 : 100}% 100%"></span></div>`;

/** Resalta el término buscado (sin importar tildes ni mayúsculas). Devuelve HTML seguro. */
function resaltar(texto, termino) {
  const t = String(texto ?? '');
  const q = sinTildes(termino).trim();
  if (!q) return esc(t);
  // Se compara letra por letra con la versión sin tildes para ubicar la coincidencia.
  const plano = [...t].map((c) => sinTildes(c));
  const unido = plano.join('');
  const i = unido.indexOf(q);
  if (i < 0) return esc(t);
  let acum = 0, ini = -1, fin = -1;
  const letras = [...t];
  for (let k = 0; k < letras.length; k++) {
    if (acum === i && ini < 0) ini = k;
    acum += plano[k].length;
    if (acum >= i + q.length) { fin = k + 1; break; }
  }
  if (ini < 0 || fin < 0) return esc(t);
  return esc(letras.slice(0, ini).join('')) + '<mark>' + esc(letras.slice(ini, fin).join('')) + '</mark>' + esc(letras.slice(fin).join(''));
}

/** Primera letra para el índice alfabético (sin tildes; símbolos especiales tal cual). */
function letraInicial(s) {
  const c = [...String(s || '').trim()][0] || '#';
  // NFKD convierte letras voladas de la transcripción (ⁿ, ᵐ) en su letra base.
  const base = sinTildes(c.normalize('NFKD')).toUpperCase();
  return /[A-ZÑ]/.test(base) ? base : c.toUpperCase();
}

/* ---------------------------------------------------------------------
   Datos compartidos (se piden una vez y se guardan en memoria)
   --------------------------------------------------------------------- */
async function lenguas() {
  if (!estado.lenguas) {
    const l = await api('GET', '/api/lenguas/estado');
    estado.lenguas = l.sort((a, b) => a.nombreLengua.localeCompare(b.nombreLengua, 'es'));
  }
  return estado.lenguas;
}
async function diccionario() {
  if (!estado.diccionario) estado.diccionario = await api('GET', '/api/palabras/diccionario');
  return estado.diccionario;
}
async function pueblos() {
  if (!estado.pueblos) {
    const p = await api('GET', '/api/pueblos/territorios');
    estado.pueblos = p.sort((a, b) => a.nombrePueblo.localeCompare(b.nombrePueblo, 'es'));
  }
  return estado.pueblos;
}
async function categorias() {
  if (!estado.categorias) estado.categorias = await api('GET', '/api/categorias');
  return estado.categorias;
}
function datosCambiaron() {
  estado.lenguas = null;
  estado.diccionario = null;
}

/** Agrupa filas de vw_diccionario (una por traducción) en entradas (una por palabra). */
function agruparPorPalabra(filas) {
  const mapa = new Map();
  for (const f of filas) {
    if (!mapa.has(f.idPalabra)) {
      mapa.set(f.idPalabra, {
        idPalabra: f.idPalabra, escrito: f.escrito, idLengua: f.idLengua,
        nombreLengua: f.nombreLengua, categorias: f.categorias, traducciones: [],
      });
    }
    mapa.get(f.idPalabra).traducciones.push({ traduccion: f.traduccion, contexto: f.contextoEjemplo });
  }
  return [...mapa.values()];
}

/* ---------------------------------------------------------------------
   Sesión y cabecera
   --------------------------------------------------------------------- */
const esEditor = () => ['editor', 'admin'].includes(estado.usuario?.rol);
const esAdmin = () => estado.usuario?.rol === 'admin';
const NOMBRE_ROL = { lector: 'Lector', editor: 'Editor (lingüista)', admin: 'Administrador' };

async function cargarSesion() {
  try {
    const s = await api('GET', '/api/auth/sesion');
    estado.usuario = s.autenticado ? s.usuario : null;
  } catch {
    estado.usuario = null;
  }
  pintarCuenta();
}

function pintarCuenta() {
  const zona = document.getElementById('zonaCuenta');
  const u = estado.usuario;
  if (!u) {
    zona.innerHTML = `
      <a class="enlace" href="#/ingresar">Ingresar</a>
      <a class="btn btn--primario btn--chico" href="#/registro">Crear cuenta</a>`;
    return;
  }
  zona.innerHTML = `
    <div class="usuario-menu" id="usuarioMenu">
      <button class="usuario-menu__boton" aria-haspopup="true" aria-expanded="false">
        <span class="avatar">${esc(iniciales(u.nombre))}</span>
        <span>${esc(u.nombre.split(' ')[0])}</span>
      </button>
      <div class="usuario-menu__lista" role="menu">
        <div class="usuario-menu__cabeza"><strong>${esc(u.nombre)}</strong><small>${esc(u.correo)}</small>
          <small>${esc(NOMBRE_ROL[u.rol] || u.rol)}</small></div>
        <a href="#/cuenta" role="menuitem">Mi cuenta e historial</a>
        ${esEditor() ? '<a href="#/agregar" role="menuitem">Agregar palabra</a>' : ''}
        ${esAdmin() ? '<a href="#/usuarios" role="menuitem">Administrar usuarios</a>' : ''}
        <a href="/swagger-ui.html" target="_blank" rel="noopener" role="menuitem">Documentación de la API</a>
        <button type="button" id="botonSalir" role="menuitem">Cerrar sesión</button>
      </div>
    </div>`;
  const menu = document.getElementById('usuarioMenu');
  const boton = menu.querySelector('.usuario-menu__boton');
  boton.addEventListener('click', (e) => {
    e.stopPropagation();
    const abierto = menu.classList.toggle('abierto');
    boton.setAttribute('aria-expanded', String(abierto));
  });
  document.getElementById('botonSalir').addEventListener('click', async () => {
    await api('POST', '/api/auth/logout').catch(() => {});
    estado.usuario = null;
    pintarCuenta();
    aviso('Cerraste sesión');
    ir('/');
  });
}
document.addEventListener('click', () => document.getElementById('usuarioMenu')?.classList.remove('abierto'));

document.getElementById('menuMovil').addEventListener('click', (e) => {
  const nav = document.getElementById('navPrincipal');
  const abierta = nav.classList.toggle('abierta');
  e.currentTarget.setAttribute('aria-expanded', String(abierta));
});

/** Exige sesión (y rol, si se indica). Devuelve false y redirige si no se cumple. */
function exigir(rol) {
  if (!estado.usuario) {
    ir('/ingresar?volver=' + encodeURIComponent(location.hash.slice(1)));
    return false;
  }
  if ((rol === 'editor' && !esEditor()) || (rol === 'admin' && !esAdmin())) {
    $app.innerHTML = `<div class="seccion"><div class="vacio">Tu cuenta no tiene permiso para ver esta página.</div></div>`;
    return false;
  }
  return true;
}

/* ---------------------------------------------------------------------
   Componentes
   --------------------------------------------------------------------- */
function htmlEntrada(e, termino = '') {
  const sig = e.traducciones.map((t) => resaltar(t.traduccion, termino)).join('; ');
  const ej = e.traducciones.find((t) => t.contexto)?.contexto;
  return `
    <a class="entrada" href="#/palabra/${e.idPalabra}">
      <span class="entrada__palabra">${resaltar(e.escrito, termino)}</span>
      <span class="entrada__meta">
        <span class="etiqueta etiqueta--lengua">${esc(e.nombreLengua)}</span>
        ${e.categorias ? `<span class="etiqueta etiqueta--cat">${esc(e.categorias)}</span>` : ''}
      </span>
      <span class="entrada__sig">${sig}</span>
      ${ej ? `<span class="entrada__ej">${esc(ej)}</span>` : ''}
    </a>`;
}

function htmlBuscador(q = '') {
  return `
    <form class="buscador" id="formBuscar" role="search">
      <label class="saltar" for="q">Palabra a buscar</label>
      <input id="q" name="q" type="search" value="${esc(q)}" placeholder="Busca en español o en una lengua indígena" autocomplete="off" required>
      <button class="btn btn--primario" type="submit">Buscar</button>
    </form>`;
}
function activarBuscador() {
  const f = document.getElementById('formBuscar');
  f?.addEventListener('submit', (e) => {
    e.preventDefault();
    const q = f.q.value.trim();
    if (q) ir('/buscar?' + new URLSearchParams({ q }));
  });
}

/* ---------------------------------------------------------------------
   Páginas
   --------------------------------------------------------------------- */

/* Inicio */
async function vistaInicio() {
  // Portada mínima: título, buscador, palabra del día y lista de lenguas.
  const [ls, dic] = await Promise.all([lenguas(), diccionario()]);
  const entradas = agruparPorPalabra(dic);
  const hoy = new Date();
  const diaDelAno = Math.floor((hoy - new Date(hoy.getFullYear(), 0, 0)) / 86400000);
  const dia = entradas[(diaDelAno * 37) % entradas.length];
  const ejemplos = ['agua', 'sol', 'madre', 'mano', 'gente'];

  $app.innerHTML = `
    <section class="inicio">
      <h1 class="inicio__titulo">Lenguare</h1>
      <p class="inicio__lema">Diccionario de lenguas indígenas de Colombia</p>
      ${htmlBuscador()}
      <div class="ejemplos">Prueba con
        ${ejemplos.map((e) => `<a href="#/buscar?q=${encodeURIComponent(e)}">${esc(e)}</a>`).join('')}
      </div>
      ${dia ? `
      <div class="inicio__dia">
        <div class="rotulo">Palabra del día · ${esc(dia.nombreLengua)}</div>
        <a class="palabra" href="#/palabra/${dia.idPalabra}">${esc(dia.escrito)}</a>
        <div class="sig">${esc(dia.traducciones.map((t) => t.traduccion).join('; '))}</div>
      </div>` : ''}
      <nav class="inicio__lenguas" aria-label="Diccionario por lengua">
        ${ls.map((l) => `<a href="#/diccionario/${l.idLengua}">${esc(l.nombreLengua)}</a>`).join('')}
      </nav>
    </section>`;
  activarBuscador();
  document.getElementById('q').focus();
}

function htmlTarjetaLengua(l) {
  return `
    <a class="tarjeta tarjeta-lengua" href="#/lengua/${l.idLengua}">
      <div class="tarjeta-lengua__fila"><span>${esc(l.familiaLinguistica || 'Familia sin clasificar')}</span>${htmlRiesgo(l.nivelRiesgo)}</div>
      <h3>${esc(l.nombreLengua)}</h3>
      ${htmlVitalidad(l.estadoVitalidad)}
      <div class="tarjeta-lengua__fila"><span>Vitalidad ${l.estadoVitalidad}/100</span>
        <span>${num(l.totalPalabras)} palabras · ${num(l.totalPueblos)} ${l.totalPueblos === 1 ? 'pueblo' : 'pueblos'}</span></div>
    </a>`;
}

/* Resultados de búsqueda */
async function vistaBuscar(params) {
  const q = (params.get('q') || '').trim();
  const idLengua = params.get('lengua') || '';
  if (!q) return ir('/');

  // Con sesión, la búsqueda queda en el historial (sp_registrar_busqueda + trigger).
  if (estado.usuario && params.get('guardar') !== '0') {
    api('POST', '/api/busquedas', { termino: q }).catch(() => {});
  }
  const filas = await api('GET', '/api/palabras/buscar?q=' + encodeURIComponent(q));
  // Primero las coincidencias exactas ("mano"), después las parciales ("hermano").
  const qn = sinTildes(q).trim();
  const exacta = (e) => sinTildes(e.escrito) === qn || e.traducciones.some((t) => sinTildes(t.traduccion) === qn);
  const todas = agruparPorPalabra(filas).sort((a, b) => exacta(b) - exacta(a));
  const conteo = new Map();
  todas.forEach((e) => conteo.set(e.idLengua, { nombre: e.nombreLengua, n: (conteo.get(e.idLengua)?.n || 0) + 1 }));
  const visibles = idLengua ? todas.filter((e) => String(e.idLengua) === idLengua) : todas;
  const enlace = (id) => {
    const p = new URLSearchParams({ q, guardar: '0' });
    if (id) p.set('lengua', id);
    return '#/buscar?' + p;
  };

  $app.innerHTML = `
    <div class="encabezado-pagina" style="max-width:620px">${htmlBuscador(q)}</div>
    <h1>Resultados para «${esc(q)}»</h1>
    <p class="muted">${todas.length} ${todas.length === 1 ? 'palabra encontrada' : 'palabras encontradas'}
      ${estado.usuario ? '· Esta búsqueda se guardó en tu historial.' : '· <a href="#/ingresar">Inicia sesión</a> para guardar tu historial de búsquedas.'}</p>
    ${todas.length ? `
      <div class="filtros">
        <a class="chip ${idLengua ? '' : 'activo'}" href="${enlace('')}">Todas <small>${todas.length}</small></a>
        ${[...conteo].map(([id, c]) => `<a class="chip ${String(id) === idLengua ? 'activo' : ''}" href="${enlace(id)}">${esc(c.nombre)} <small>${c.n}</small></a>`).join('')}
      </div>
      <div class="entradas">${visibles.map((e) => htmlEntrada(e, q)).join('')}</div>`
    : `<div class="vacio">
        <p>No encontramos «${esc(q)}» en el diccionario.</p>
        <p>Revisa la escritura, prueba con una palabra más corta o <a href="#/diccionario">recorre el diccionario</a>.</p>
      </div>`}`;
  activarBuscador();
}

/* Diccionario A–Z */
async function vistaDiccionario(params, idLenguaRuta) {
  const [ls, dic] = await Promise.all([lenguas(), diccionario()]);
  const idLengua = idLenguaRuta ? Number(idLenguaRuta) : null;
  const lengua = ls.find((l) => l.idLengua === idLengua);
  const orden = params.get('orden') === 'es' ? 'es' : 'ind';
  const filas = idLengua ? dic.filter((f) => f.idLengua === idLengua) : dic;
  const base = idLengua ? `#/diccionario/${idLengua}` : '#/diccionario';

  $app.innerHTML = `
    <div class="migas"><a href="#/">Inicio</a> › Diccionario${lengua ? ' › ' + esc(lengua.nombreLengua) : ''}</div>
    <div class="diccionario">
      <aside class="lateral">
        <h3>Lenguas</h3>
        <ul class="lateral__lista">
          <li><a href="#/diccionario${orden === 'es' ? '?orden=es' : ''}" class="${idLengua ? '' : 'activo'}">Todas <small>${agruparPorPalabra(dic).length}</small></a></li>
          ${ls.map((l) => `<li><a href="#/diccionario/${l.idLengua}${orden === 'es' ? '?orden=es' : ''}" class="${l.idLengua === idLengua ? 'activo' : ''}">
              ${esc(l.nombreLengua)} <small>${num(l.totalPalabras)}</small></a></li>`).join('')}
        </ul>
        ${lengua ? `<div class="tarjeta">
          <div class="tarjeta-lengua__fila"><span>${esc(lengua.familiaLinguistica || '')}</span>${htmlRiesgo(lengua.nivelRiesgo)}</div>
          <p style="margin:.6rem 0">${htmlVitalidad(lengua.estadoVitalidad)}</p>
          <a href="#/lengua/${lengua.idLengua}">Sobre esta lengua →</a></div>` : ''}
      </aside>
      <section>
        <h1>${lengua ? esc(lengua.nombreLengua) : 'Diccionario'}</h1>
        <div class="herramientas">
          <input type="search" id="filtro" placeholder="Filtrar esta lista…" aria-label="Filtrar la lista">
          <div class="conmutador" role="group" aria-label="Orden">
            <button type="button" data-orden="ind" class="${orden === 'ind' ? 'activo' : ''}">${lengua ? esc(lengua.nombreLengua) : 'Lengua'} → Español</button>
            <button type="button" data-orden="es" class="${orden === 'es' ? 'activo' : ''}">Español → ${lengua ? esc(lengua.nombreLengua) : 'Lengua'}</button>
          </div>
        </div>
        <nav class="abc" id="abc" aria-label="Índice alfabético"></nav>
        <div id="lista"></div>
      </section>
    </div>`;

  $app.querySelectorAll('[data-orden]').forEach((b) => b.addEventListener('click', () => {
    ir((base + (b.dataset.orden === 'es' ? '?orden=es' : '')).slice(1));
  }));

  const pintar = (filtro) => {
    const f = sinTildes(filtro).trim();
    let items;
    if (orden === 'ind') {
      items = agruparPorPalabra(filas)
        .filter((e) => !f || sinTildes(e.escrito).includes(f) || e.traducciones.some((t) => sinTildes(t.traduccion).includes(f)))
        .map((e) => ({ clave: e.escrito, html: htmlEntrada(e, filtro) }));
    } else {
      // Español → lengua: una entrada por significado con todas sus palabras.
      const porSig = new Map();
      for (const r of filas) {
        const k = sinTildes(r.traduccion);
        if (!porSig.has(k)) porSig.set(k, { sig: r.traduccion, palabras: [] });
        porSig.get(k).palabras.push(r);
      }
      items = [...porSig.values()]
        .filter((s) => !f || sinTildes(s.sig).includes(f) || s.palabras.some((p) => sinTildes(p.escrito).includes(f)))
        .map((s) => ({
          clave: s.sig,
          html: `<div class="entrada">
              <span class="entrada__palabra">${resaltar(s.sig, filtro)}</span><span></span>
              <span class="entrada__sig">${s.palabras.map((p) => `<a href="#/palabra/${p.idPalabra}" style="font-family:var(--serif);font-weight:600">${resaltar(p.escrito, filtro)}</a>${idLengua ? '' : ` <span class="etiqueta etiqueta--lengua">${esc(p.nombreLengua)}</span>`}`).join(' &nbsp;·&nbsp; ')}</span>
            </div>`,
        }));
    }
    items.sort((a, b) => sinTildes(a.clave).localeCompare(sinTildes(b.clave), 'es'));

    const grupos = new Map();
    items.forEach((it) => {
      const l = letraInicial(it.clave);
      if (!grupos.has(l)) grupos.set(l, []);
      grupos.get(l).push(it.html);
    });
    const abc = 'ABCDEFGHIJKLMNÑOPQRSTUVWXYZ'.split('');
    const extras = [...grupos.keys()].filter((k) => !abc.includes(k));
    document.getElementById('abc').innerHTML = [...abc, ...extras]
      .map((l) => (grupos.has(l) ? `<a href="#" data-letra="${esc(l)}">${esc(l)}</a>` : `<span>${esc(l)}</span>`)).join('');
    document.getElementById('lista').innerHTML = items.length
      ? [...grupos].map(([l, hs], i) => `<h2 class="letra" id="letra-${i}" data-l="${esc(l)}">${esc(l)}</h2><div class="entradas">${hs.join('')}</div>`).join('')
      : '<div class="vacio">Ninguna palabra coincide con el filtro.</div>';
  };
  pintar('');
  document.getElementById('filtro').addEventListener('input', (e) => pintar(e.target.value));
  document.getElementById('abc').addEventListener('click', (e) => {
    const a = e.target.closest('[data-letra]');
    if (!a) return;
    e.preventDefault();
    [...document.querySelectorAll('.letra')].find((h) => h.dataset.l === a.dataset.letra)?.scrollIntoView({ behavior: 'smooth' });
  });
}

/* Ficha de una palabra */
async function vistaPalabra(params, id) {
  const [ficha, ls] = await Promise.all([api('GET', `/api/palabras/${id}/ficha`), lenguas()]);
  const p = ficha.acepciones[0];
  if (!p) {
    $app.innerHTML = '<div class="seccion"><div class="vacio">Esta palabra no tiene traducciones registradas.</div></div>';
    return;
  }
  const lengua = ls.find((l) => l.idLengua === p.idLengua);
  const porSig = new Map();
  ficha.equivalentes.forEach((e) => {
    const k = e.traduccion;
    if (!porSig.has(k)) porSig.set(k, []);
    porSig.get(k).push(e);
  });

  $app.innerHTML = `
    <div class="migas"><a href="#/">Inicio</a> › <a href="#/diccionario/${p.idLengua}">${esc(p.nombreLengua)}</a> › ${esc(p.escrito)}</div>
    <div class="ficha">
      <article>
        <header class="ficha__cabeza">
          <h1 class="ficha__palabra">${esc(p.escrito)}</h1>
          <div class="ficha__meta">
            <a class="etiqueta etiqueta--lengua" href="#/lengua/${p.idLengua}">${esc(p.nombreLengua)}</a>
            ${p.categorias ? `<span class="etiqueta etiqueta--cat">${esc(p.categorias)}</span>` : ''}
            ${p.familiaLinguistica ? `<span class="muted">Familia ${esc(p.familiaLinguistica)}</span>` : ''}
          </div>
        </header>
        <h2>Significado${ficha.acepciones.length > 1 ? 's' : ''} en español</h2>
        <ol class="acepciones">
          ${ficha.acepciones.map((a) => `<li><div class="sig">${esc(a.traduccion)}</div>${a.contextoEjemplo ? `<div class="ej">${esc(a.contextoEjemplo)}</div>` : ''}</li>`).join('')}
        </ol>

        <section class="seccion">
          <h2>La misma idea en otras lenguas</h2>
          ${porSig.size ? [...porSig].map(([sig, eqs]) => `
            <div class="tarjeta" style="margin-bottom:1rem">
              <h3>«${esc(sig)}»</h3>
              <table class="equivalentes">${eqs.map((e) => `
                <tr><td>${esc(e.nombreLengua)}</td><td><a href="#/palabra/${e.idPalabra}">${esc(e.escrito)}</a></td></tr>`).join('')}
              </table>
            </div>`).join('')
            : '<p class="muted">Todavía no hay palabras de otras lenguas con este significado.</p>'}
        </section>

        ${esEditor() ? `
        <section class="tarjeta">
          <h2>Edición</h2>
          <details><summary>Agregar otro significado</summary>
            <form id="formTraduccion" style="margin-top:1rem">
              <div class="campo"><label for="nuevaTrad">Significado en español</label><input id="nuevaTrad" name="traduccion" required maxlength="255"></div>
              <div class="campo"><label for="nuevoCtx">Ejemplo o nota (opcional)</label><textarea id="nuevoCtx" name="contexto" rows="2" maxlength="255"></textarea></div>
              <button class="btn btn--primario">Guardar significado</button>
            </form>
          </details>
          <details style="margin-top:.8rem"><summary>Corregir la escritura</summary>
            <form id="formEscrito" style="margin-top:1rem;display:flex;gap:.5rem">
              <input name="escrito" value="${esc(p.escrito)}" required maxlength="100" aria-label="Forma escrita">
              <button class="btn btn--primario">Guardar</button>
            </form>
          </details>
          ${esAdmin() ? '<p style="margin-top:1rem"><button class="btn btn--peligro" id="botonEliminar">Eliminar esta palabra</button></p>' : ''}
        </section>` : ''}
      </article>

      <aside>
        ${lengua ? `
        <div class="tarjeta">
          <h3>Sobre el ${esc(lengua.nombreLengua)}</h3>
          <dl class="dato-lengua">
            <dt>Familia lingüística</dt><dd>${esc(lengua.familiaLinguistica || 'Sin clasificar')}</dd>
            <dt>Nivel de riesgo</dt><dd>${htmlRiesgo(lengua.nivelRiesgo)}</dd>
            <dt>Vitalidad</dt><dd>${htmlVitalidad(lengua.estadoVitalidad)} <small class="muted">${lengua.estadoVitalidad}/100</small></dd>
            <dt>En el diccionario</dt><dd>${num(lengua.totalPalabras)} palabras</dd>
          </dl>
          <p style="margin-top:1rem"><a href="#/diccionario/${lengua.idLengua}">Todas las palabras en ${esc(lengua.nombreLengua)} →</a></p>
        </div>` : ''}
        <div class="tarjeta" style="margin-top:1rem">
          <h3>Tradúcela en contexto</h3>
          <p class="muted">Usa el traductor para ver esta palabra junto a otras.</p>
          <a class="btn btn--borde btn--chico" href="#/traductor?texto=${encodeURIComponent(p.escrito)}&de=${p.idLengua}">Abrir en el traductor</a>
        </div>
      </aside>
    </div>`;

  document.getElementById('formTraduccion')?.addEventListener('submit', async (e) => {
    e.preventDefault();
    const f = e.target;
    try {
      await api('POST', `/api/palabras/${id}/traducciones`, { traduccion: f.traduccion.value.trim(), contextoEjemplo: f.contexto.value.trim() || null });
      datosCambiaron();
      aviso('Significado agregado');
      enrutar();
    } catch (err) { aviso(err.message, true); }
  });
  document.getElementById('formEscrito')?.addEventListener('submit', async (e) => {
    e.preventDefault();
    try {
      await api('PUT', `/api/palabras/${id}`, { escrito: e.target.escrito.value.trim() });
      datosCambiaron();
      aviso('Escritura corregida');
      enrutar();
    } catch (err) { aviso(err.message, true); }
  });
  document.getElementById('botonEliminar')?.addEventListener('click', async () => {
    if (!confirm(`¿Eliminar «${p.escrito}» y todas sus traducciones? Esta acción no se puede deshacer.`)) return;
    try {
      await api('DELETE', `/api/palabras/${id}`);
      datosCambiaron();
      aviso('Palabra eliminada');
      ir('/diccionario/' + p.idLengua);
    } catch (err) { aviso(err.message, true); }
  });
}

/* Traductor */
async function vistaTraductor(params) {
  const ls = await lenguas();
  const t = { de: params.get('de') || 'es', a: params.get('a') || '', texto: params.get('texto') || '' };
  if (t.de !== 'es') t.a = 'es';
  else if (!t.a || t.a === 'es') t.a = String(ls.find((l) => /muisca/i.test(l.nombreLengua))?.idLengua || ls[0].idLengua);

  const opcionesLenguas = (sel) => ls.map((l) => `<option value="${l.idLengua}" ${String(l.idLengua) === sel ? 'selected' : ''}>${esc(l.nombreLengua)}</option>`).join('');
  const ejemplos = ['agua', 'sol y luna', 'madre tierra', 'uno dos tres', 'yo', 'gente'];

  $app.innerHTML = `
    <div class="encabezado-pagina">
      <h1>Traductor</h1>
      <p>Traduce palabras y frases cortas entre el español y las lenguas indígenas del diccionario.
         La traducción es palabra por palabra: sirve para aprender vocabulario, no para textos completos.</p>
    </div>
    <div class="traductor">
      <div class="traductor__barra">
        <select id="selDe" aria-label="Idioma de origen">
          <option value="es" ${t.de === 'es' ? 'selected' : ''}>Español</option>
          ${opcionesLenguas(t.de)}
        </select>
        <button class="intercambiar" id="botonIntercambiar" title="Intercambiar idiomas" aria-label="Intercambiar idiomas">⇄</button>
        <select id="selA" aria-label="Idioma de destino"></select>
      </div>
      <div class="traductor__paneles">
        <div><textarea id="texto" maxlength="500" placeholder="Escribe aquí…" aria-label="Texto a traducir">${esc(t.texto)}</textarea></div>
        <div><div class="salida" id="salida" aria-live="polite"><span class="muted">La traducción aparecerá aquí.</span></div></div>
      </div>
      <div class="traductor__pie"><span id="cobertura"></span><span id="contador">0/500</span></div>
    </div>
    <div class="ejemplos" style="color:var(--tinta-suave)">Ejemplos:
      ${ejemplos.map((e) => `<button class="chip" type="button" data-ej="${esc(e)}">${esc(e)}</button>`).join('')}
    </div>
    <section class="seccion">
      <h2>Palabra por palabra</h2>
      <div class="glosas" id="glosas"><p class="muted">Escribe algo para ver cada palabra con sus equivalentes.</p></div>
    </section>`;

  const selDe = document.getElementById('selDe');
  const selA = document.getElementById('selA');
  const texto = document.getElementById('texto');

  const pintarDestino = () => {
    if (selDe.value === 'es') {
      const actual = selA.value && selA.value !== 'es' ? selA.value : t.a;
      selA.innerHTML = opcionesLenguas(actual) + `<option value="todas" ${actual === 'todas' ? 'selected' : ''}>Todas las lenguas</option>`;
    } else {
      selA.innerHTML = '<option value="es" selected>Español</option>';
    }
  };
  pintarDestino();

  let ultimo = null;
  let temporizador;
  const traducir = async () => {
    const valor = texto.value.trim();
    document.getElementById('contador').textContent = `${texto.value.length}/500`;
    if (!valor) {
      document.getElementById('salida').innerHTML = '<span class="muted">La traducción aparecerá aquí.</span>';
      document.getElementById('glosas').innerHTML = '<p class="muted">Escribe algo para ver cada palabra con sus equivalentes.</p>';
      document.getElementById('cobertura').textContent = '';
      return;
    }
    const direccion = selDe.value === 'es' ? 'es' : 'ind';
    const idLengua = direccion === 'es' ? (selA.value === 'todas' ? '' : selA.value) : selDe.value;
    const p = new URLSearchParams({ texto: valor, direccion });
    if (idLengua) p.set('idLengua', idLengua);
    const pedido = p.toString();
    ultimo = pedido;
    try {
      const r = await api('GET', '/api/traducir?' + pedido);
      if (ultimo !== pedido) return; // llegó una respuesta vieja
      pintarTraduccion(r, direccion, !idLengua);
    } catch (err) { aviso(err.message, true); }
  };
  const programar = () => { clearTimeout(temporizador); temporizador = setTimeout(traducir, 350); };

  texto.addEventListener('input', programar);
  selDe.addEventListener('change', () => { pintarDestino(); traducir(); });
  selA.addEventListener('change', traducir);
  document.getElementById('botonIntercambiar').addEventListener('click', () => {
    const salida = [...document.querySelectorAll('#salida .palabra-traducida')].map((s) => s.textContent).join(' ');
    if (selDe.value === 'es') {
      if (selA.value === 'todas') return aviso('Elige una lengua de destino para intercambiar');
      const destino = selA.value;
      selDe.value = destino;
      t.a = 'es';
    } else {
      t.a = selDe.value;
      selDe.value = 'es';
    }
    pintarDestino();
    if (salida) texto.value = salida;
    traducir();
  });
  $app.querySelectorAll('[data-ej]').forEach((b) => b.addEventListener('click', () => {
    if (selDe.value !== 'es') { t.a = selDe.value; selDe.value = 'es'; pintarDestino(); }
    texto.value = b.dataset.ej;
    traducir();
  }));
  if (t.texto) traducir();
  texto.focus();
}

function pintarTraduccion(r, direccion, todas) {
  const segs = r.segmentos;
  const contenido = segs.filter((s) => !s.funcional);
  const encontrados = contenido.filter((s) => s.opciones.length).length;
  const salida = document.getElementById('salida');
  const desconocida = (s) => (s.funcional
    ? `<span class="funcional" title="Artículo o preposición: no se traduce">${esc(s.fragmento)}</span>`
    : `<span class="desconocida" title="No está en el diccionario">${esc(s.fragmento)}</span>`);

  if (direccion === 'es' && todas) {
    // Una línea por lengua, ordenadas por cuántas palabras cubren.
    const porLengua = new Map();
    segs.forEach((s, i) => s.opciones.forEach((o) => {
      if (!porLengua.has(o.idLengua)) porLengua.set(o.idLengua, { nombre: o.nombreLengua, partes: new Map() });
      const pl = porLengua.get(o.idLengua);
      if (!pl.partes.has(i)) pl.partes.set(i, o);
    }));
    const filas = [...porLengua.values()].sort((a, b) => b.partes.size - a.partes.size || a.nombre.localeCompare(b.nombre, 'es'));
    salida.innerHTML = filas.length ? filas.map((pl) => `
      <div class="salida-lengua"><small>${esc(pl.nombre)}</small>
        ${segs.map((s, i) => (pl.partes.has(i) ? `<a href="#/palabra/${pl.partes.get(i).idPalabra}" class="palabra-traducida">${esc(pl.partes.get(i).escrito)}</a>` : desconocida(s))).join(' ')}
      </div>`).join('') : '<span class="muted">Ninguna palabra está en el diccionario.</span>';
  } else {
    salida.innerHTML = segs.map((s) => {
      if (!s.opciones.length) return desconocida(s);
      const o = s.opciones[0];
      const txt = direccion === 'es' ? o.escrito : o.traduccion;
      return `<a href="#/palabra/${o.idPalabra}" class="palabra-traducida">${esc(txt)}</a>`;
    }).join(' ');
  }

  document.getElementById('cobertura').textContent =
    `${encontrados} de ${contenido.length} ${contenido.length === 1 ? 'palabra encontrada' : 'palabras encontradas'} en el diccionario`;
  document.getElementById('glosas').innerHTML = contenido.map((s) => {
    if (!s.opciones.length) return `<div class="glosa glosa--vacia"><div class="glosa__origen">${esc(s.fragmento)}</div>Sin coincidencias</div>`;
    return `<div class="glosa"><div class="glosa__origen">${esc(s.fragmento)}</div><ul>
      ${s.opciones.slice(0, 12).map((o) => `<li><a href="#/palabra/${o.idPalabra}">${esc(direccion === 'es' ? o.escrito : o.traduccion)}</a>
        <small class="muted">${esc(direccion === 'es' ? o.nombreLengua : o.categorias || '')}</small></li>`).join('')}
    </ul></div>`;
  }).join('');
}

/* Lenguas */
async function vistaLenguas() {
  const ls = await lenguas();
  $app.innerHTML = `
    <div class="encabezado-pagina">
      <h1>Lenguas</h1>
      <p>La vitalidad (0 a 100) resume qué tanto se transmite la lengua entre generaciones. Con ella la base de
         datos calcula el nivel de riesgo: segura, vulnerable, en peligro, severamente en peligro, críticamente en peligro o extinta.</p>
    </div>
    <div class="rejilla">${ls.map(htmlTarjetaLengua).join('')}</div>`;
}

async function vistaLengua(params, id) {
  const [ls, dic, ps] = await Promise.all([lenguas(), diccionario(), pueblos()]);
  const l = ls.find((x) => x.idLengua === Number(id));
  if (!l) throw Object.assign(new Error('Esa lengua no existe'), { status: 404 });
  const entradas = agruparPorPalabra(dic.filter((f) => f.idLengua === l.idLengua));
  const suyos = ps.filter((p) => p.idLengua === l.idLengua);

  $app.innerHTML = `
    <div class="migas"><a href="#/">Inicio</a> › <a href="#/lenguas">Lenguas</a> › ${esc(l.nombreLengua)}</div>
    <div class="ficha">
      <article>
        <header class="ficha__cabeza">
          <h1 class="ficha__palabra">${esc(l.nombreLengua)}</h1>
          <div class="ficha__meta">${htmlRiesgo(l.nivelRiesgo)}<span class="muted">Familia ${esc(l.familiaLinguistica || 'sin clasificar')}</span></div>
        </header>
        <section>
          <div class="seccion__titulo"><h2>Vocabulario</h2><a href="#/diccionario/${l.idLengua}">Ver las ${entradas.length} palabras →</a></div>
          <div class="entradas">${entradas.slice(0, 8).map((e) => htmlEntrada(e)).join('') || '<div class="vacio">Sin palabras todavía.</div>'}</div>
        </section>
      </article>
      <aside>
        <div class="tarjeta">
          <h3>Vitalidad</h3>
          ${htmlVitalidad(l.estadoVitalidad)}
          <p style="margin-top:.5rem"><strong style="font-size:1.6rem;font-family:var(--serif)">${l.estadoVitalidad}</strong> <span class="muted">de 100</span></p>
          <dl class="dato-lengua">
            <dt>Palabras registradas</dt><dd>${num(l.totalPalabras)}</dd>
            <dt>Pueblos que la hablan</dt><dd>${num(l.totalPueblos)}</dd>
          </dl>
        </div>
        <div class="tarjeta" style="margin-top:1rem">
          <h3>Pueblos</h3>
          ${suyos.length ? suyos.map((p) => `<p><a href="#/pueblo/${p.idPueblo}"><strong>${esc(p.nombrePueblo)}</strong></a><br>
            <small class="muted">${esc(p.territorios || '')}</small></p>`).join('') : '<p class="muted">Sin pueblos registrados.</p>'}
        </div>
      </aside>
    </div>`;
}

/* Pueblos */
async function vistaPueblos() {
  const ps = await pueblos();
  $app.innerHTML = `
    <div class="encabezado-pagina">
      <h1>Pueblos indígenas</h1>
      <p>Cada pueblo habla una lengua y habita uno o varios territorios. Entra a cada pueblo para conocer sus datos culturales.</p>
      <input type="search" id="filtroPueblos" placeholder="Buscar pueblo, lengua o departamento…" style="max-width:380px" aria-label="Filtrar pueblos">
    </div>
    <div class="rejilla" id="listaPueblos"></div>`;
  const pintar = (f) => {
    const q = sinTildes(f);
    const vis = ps.filter((p) => !q || sinTildes([p.nombrePueblo, p.autodenominacion, p.nombreLengua, p.territorios].join(' ')).includes(q));
    document.getElementById('listaPueblos').innerHTML = vis.map((p) => `
      <a class="tarjeta tarjeta-pueblo tarjeta-lengua" href="#/pueblo/${p.idPueblo}">
        <h3>${esc(p.nombrePueblo)}</h3>
        <div class="auto">${p.autodenominacion ? 'Se nombran ' + esc(p.autodenominacion) : '&nbsp;'}</div>
        <dl>
          <dt>Lengua</dt><dd>${esc(p.nombreLengua)}</dd>
          <dt>Población</dt><dd>${p.poblacionEstimada ? num(p.poblacionEstimada) + ' personas' : 'Sin dato'}</dd>
          <dt>Territorio</dt><dd>${esc(p.territorios || 'Sin dato')}</dd>
        </dl>
      </a>`).join('') || '<div class="vacio">Ningún pueblo coincide.</div>';
  };
  pintar('');
  document.getElementById('filtroPueblos').addEventListener('input', (e) => pintar(e.target.value));
}

async function vistaPueblo(params, id) {
  const [ps, datos] = await Promise.all([pueblos(), api('GET', `/api/pueblos/${id}/datos-culturales`)]);
  const p = ps.find((x) => x.idPueblo === Number(id));
  if (!p) throw Object.assign(new Error('Ese pueblo no existe'), { status: 404 });

  $app.innerHTML = `
    <div class="migas"><a href="#/">Inicio</a> › <a href="#/pueblos">Pueblos</a> › ${esc(p.nombrePueblo)}</div>
    <div class="ficha">
      <article>
        <header class="ficha__cabeza">
          <h1 class="ficha__palabra">${esc(p.nombrePueblo)}</h1>
          <div class="ficha__meta">${p.autodenominacion ? `<span class="muted">Autodenominación: <em>${esc(p.autodenominacion)}</em></span>` : ''}</div>
        </header>
        <h2>Datos culturales</h2>
        <div class="datos-culturales">
          ${datos.map((d) => `<div class="tarjeta dato"><h3>${esc(d.tipoDato)}</h3><p>${esc(d.descripcion)}</p></div>`).join('') || '<div class="vacio">Aún no hay datos culturales.</div>'}
        </div>
        ${esEditor() ? `
        <section class="tarjeta" style="margin-top:1.5rem">
          <h2>Agregar dato cultural</h2>
          <form id="formDato">
            <div class="campo"><label for="tipoDato">Tipo</label><input id="tipoDato" name="tipo" required maxlength="100" placeholder="Gastronomía, ritual, artesanía…"></div>
            <div class="campo"><label for="descDato">Descripción</label><textarea id="descDato" name="desc" rows="3" required maxlength="500"></textarea></div>
            <button class="btn btn--primario">Guardar</button>
          </form>
        </section>` : ''}
      </article>
      <aside>
        <div class="tarjeta">
          <dl class="dato-lengua">
            <dt>Lengua</dt><dd><a href="#/lengua/${p.idLengua}">${esc(p.nombreLengua)}</a> ${htmlRiesgo(p.nivelRiesgoLengua)}</dd>
            <dt>Población estimada</dt><dd>${p.poblacionEstimada ? num(p.poblacionEstimada) + ' personas' : 'Sin dato'}</dd>
            <dt>Territorios</dt><dd>${esc(p.territorios || 'Sin dato')}</dd>
            <dt>Vitalidad de la lengua en el pueblo</dt><dd>${htmlVitalidad(p.vitalidadPueblo)} <small class="muted">${p.vitalidadPueblo}/100</small></dd>
          </dl>
          <p style="margin-top:1rem"><a class="btn btn--borde btn--chico" href="#/diccionario/${p.idLengua}">Palabras en ${esc(p.nombreLengua)}</a></p>
        </div>
      </aside>
    </div>`;

  document.getElementById('formDato')?.addEventListener('submit', async (e) => {
    e.preventDefault();
    try {
      await api('POST', `/api/pueblos/${id}/datos-culturales`, { tipoDato: e.target.tipo.value.trim(), descripcion: e.target.desc.value.trim() });
      aviso('Dato cultural agregado');
      enrutar();
    } catch (err) { aviso(err.message, true); }
  });
}

/* Ingresar y registro */
function htmlAcceso(titulo, cita, formulario) {
  return `<div class="acceso"><div class="acceso__form">${formulario}</div></div>`;
}

function vistaIngresar(params) {
  const volver = params.get('volver') || '/cuenta';
  if (estado.usuario) return ir(volver);
  $app.innerHTML = htmlAcceso('Bienvenido de nuevo', '«Muysccubun»: la lengua de la gente.', `
    <h1>Ingresar</h1>
    <p class="muted">¿No tienes cuenta? <a href="#/registro?volver=${encodeURIComponent(volver)}">Regístrate gratis</a></p>
    <form id="formIngresar" novalidate>
      <div id="errorForm"></div>
      <div class="campo"><label for="correo">Correo electrónico</label><input id="correo" name="correo" type="email" autocomplete="username" required></div>
      <div class="campo"><label for="clave">Contraseña</label><input id="clave" name="clave" type="password" autocomplete="current-password" required></div>
      <button class="btn btn--primario" style="width:100%">Ingresar</button>
    </form>`);
  const f = document.getElementById('formIngresar');
  f.correo.focus();
  f.addEventListener('submit', async (e) => {
    e.preventDefault();
    const boton = f.querySelector('button');
    boton.disabled = true;
    try {
      estado.usuario = await api('POST', '/api/auth/login', { correo: f.correo.value, clave: f.clave.value });
      pintarCuenta();
      aviso(`Hola, ${estado.usuario.nombre.split(' ')[0]}`);
      ir(volver);
    } catch (err) {
      document.getElementById('errorForm').innerHTML = `<div class="error-form">${esc(err.message)}</div>`;
      boton.disabled = false;
    }
  });
}

function vistaRegistro(params) {
  const volver = params.get('volver') || '/cuenta';
  if (estado.usuario) return ir(volver);
  $app.innerHTML = htmlAcceso('Únete a Lenguare', '«Uma kiwe»: Madre Tierra, en nasa yuwe.', `
    <h1>Crear cuenta</h1>
    <p class="muted">¿Ya tienes cuenta? <a href="#/ingresar?volver=${encodeURIComponent(volver)}">Ingresa</a></p>
    <form id="formRegistro" novalidate>
      <div id="errorForm"></div>
      <div class="campo"><label for="nombre">Nombre</label><input id="nombre" name="nombre" autocomplete="name" required maxlength="100"></div>
      <div class="campo"><label for="correo">Correo electrónico</label><input id="correo" name="correo" type="email" autocomplete="email" required maxlength="150"></div>
      <div class="campo"><label for="clave">Contraseña</label><input id="clave" name="clave" type="password" autocomplete="new-password" required minlength="8" maxlength="72"><small>Mínimo 8 caracteres.</small></div>
      <div class="campo"><label for="clave2">Repite la contraseña</label><input id="clave2" name="clave2" type="password" autocomplete="new-password" required></div>
      <button class="btn btn--primario" style="width:100%">Crear cuenta</button>
    </form>`);
  const f = document.getElementById('formRegistro');
  f.nombre.focus();
  f.addEventListener('submit', async (e) => {
    e.preventDefault();
    const error = (m) => { document.getElementById('errorForm').innerHTML = `<div class="error-form">${esc(m)}</div>`; };
    if (f.clave.value.length < 8) return error('La contraseña debe tener al menos 8 caracteres.');
    if (f.clave.value !== f.clave2.value) return error('Las contraseñas no coinciden.');
    const boton = f.querySelector('button');
    boton.disabled = true;
    try {
      estado.usuario = await api('POST', '/api/auth/registro', { nombre: f.nombre.value, correo: f.correo.value, clave: f.clave.value });
      pintarCuenta();
      aviso('Cuenta creada. ¡Bienvenido!');
      ir(volver);
    } catch (err) {
      error(err.message);
      boton.disabled = false;
    }
  });
}

/* Mi cuenta */
async function vistaCuenta() {
  if (!exigir()) return;
  const [r, h] = await Promise.all([api('GET', '/api/mi/resumen'), api('GET', '/api/mi/historial')]);
  const u = r.usuario;
  $app.innerHTML = `
    <div class="encabezado-pagina perfil">
      <span class="avatar">${esc(iniciales(u.nombre))}</span>
      <div><h1 style="margin:0">${esc(u.nombre)}</h1>
        <div class="muted">${esc(u.correo)} · ${esc(NOMBRE_ROL[u.rol] || u.rol)} · desde el ${esc(fecha(u.fechaRegistro))}</div></div>
    </div>
    <div class="cifras" style="margin-top:1rem">
      <div class="cifra"><strong>${num(r.totalBusquedas)}</strong><span>búsquedas</span></div>
      <div class="cifra"><strong>${num(r.busquedasConResultado)}</strong><span>con resultado</span></div>
      <div class="cifra"><strong>${Number(r.tasaExito).toLocaleString('es-CO')}%</strong><span>tasa de éxito</span></div>
      <div class="cifra"><strong>${num(r.palabrasDistintas)}</strong><span>palabras distintas encontradas</span></div>
    </div>
    <section class="seccion">
      <h2>Mi historial de búsquedas</h2>
      ${h.length ? `<div class="tarjeta" style="padding:0 1rem;overflow-x:auto"><table class="tabla-simple">
        <thead><tr><th>Fecha</th><th>Búsqueda</th><th>Palabras encontradas</th></tr></thead>
        <tbody>${h.map((x) => `<tr>
          <td class="muted" style="white-space:nowrap">${esc(fechaHora(x.fechaHora))}</td>
          <td><a href="#/buscar?q=${encodeURIComponent(x.terminoBuscado)}&guardar=0">${esc(x.terminoBuscado)}</a></td>
          <td class="palabras">${x.palabrasEncontradas.length ? x.palabrasEncontradas.map((p) => `<a href="#/palabra/${p.idPalabra}">${esc(p.escrito)}</a>`).join('') : '<span class="muted">Sin coincidencias exactas</span>'}</td>
        </tr>`).join('')}</tbody></table></div>`
        : '<div class="vacio">Todavía no has buscado nada. <a href="#/">Empieza aquí</a>.</div>'}
    </section>`;
}

/* Agregar palabra (editor o admin) */
async function vistaAgregar() {
  if (!exigir('editor')) return;
  const [ls, cs] = await Promise.all([lenguas(), categorias()]);
  $app.innerHTML = `
    <div class="encabezado-pagina">
      <h1>Agregar palabra</h1>
      <p>La palabra, su lengua, su categoría y su significado se guardan juntos en una sola transacción
         (procedimiento <code>sp_registrar_palabra</code>): si algo falla, no se guarda nada.</p>
    </div>
    <form class="tarjeta" id="formPalabra" style="max-width:640px">
      <div id="errorForm"></div>
      <div class="campo"><label for="escrito">Palabra en lengua indígena</label><input id="escrito" name="escrito" required maxlength="100"></div>
      <div class="campo"><label for="idLengua">Lengua</label><select id="idLengua" name="idLengua" required>
        ${ls.map((l) => `<option value="${l.idLengua}">${esc(l.nombreLengua)}</option>`).join('')}</select></div>
      <div class="campo"><label for="idCategoria">Categoría gramatical</label><select id="idCategoria" name="idCategoria" required>
        ${cs.map((c) => `<option value="${c.idCategoria}">${esc(c.nombreCategoria)}</option>`).join('')}</select></div>
      <div class="campo"><label for="traduccion">Significado en español</label><input id="traduccion" name="traduccion" required maxlength="255"></div>
      <div class="campo"><label for="contexto">Ejemplo o nota (opcional)</label><textarea id="contexto" name="contexto" rows="3" maxlength="255"></textarea></div>
      <button class="btn btn--primario">Guardar palabra</button>
    </form>`;
  const f = document.getElementById('formPalabra');
  f.addEventListener('submit', async (e) => {
    e.preventDefault();
    try {
      const p = await api('POST', '/api/palabras', {
        escrito: f.escrito.value.trim(), idLengua: Number(f.idLengua.value), idCategoria: Number(f.idCategoria.value),
        traduccion: f.traduccion.value.trim(), contextoEjemplo: f.contexto.value.trim() || null,
      });
      datosCambiaron();
      aviso('Palabra guardada');
      ir('/palabra/' + p.idPalabra);
    } catch (err) {
      document.getElementById('errorForm').innerHTML = `<div class="error-form">${esc(err.message)}</div>`;
    }
  });
}

/* Administrar usuarios (admin) */
async function vistaUsuarios() {
  if (!exigir('admin')) return;
  const us = await api('GET', '/api/usuarios');
  $app.innerHTML = `
    <div class="encabezado-pagina"><h1>Usuarios</h1><p>Cambia el rol de cada cuenta. Los editores pueden agregar y corregir palabras; los administradores, además, eliminar.</p></div>
    <div class="tarjeta" style="padding:0 1rem;overflow-x:auto"><table class="tabla-simple">
      <thead><tr><th>Nombre</th><th>Correo</th><th>Registro</th><th>Rol</th></tr></thead>
      <tbody>${us.map((u) => `<tr>
        <td>${esc(u.nombre)}</td><td>${esc(u.correo)}</td><td class="muted">${esc(u.fechaRegistro || '')}</td>
        <td><select data-id="${u.idUsuario}" aria-label="Rol de ${esc(u.nombre)}" ${u.idUsuario === estado.usuario.idUsuario ? 'disabled title="No puedes cambiar tu propio rol"' : ''}>
          ${['lector', 'editor', 'admin'].map((r) => `<option value="${r}" ${u.rol === r ? 'selected' : ''}>${NOMBRE_ROL[r]}</option>`).join('')}
        </select></td></tr>`).join('')}</tbody></table></div>`;
  $app.querySelectorAll('select[data-id]').forEach((s) => s.addEventListener('change', async () => {
    const u = us.find((x) => String(x.idUsuario) === s.dataset.id);
    try {
      await api('PUT', `/api/usuarios/${u.idUsuario}`, { nombre: u.nombre, correo: u.correo, rol: s.value, fechaRegistro: u.fechaRegistro });
      u.rol = s.value;
      aviso(`${u.nombre} ahora es ${NOMBRE_ROL[s.value].toLowerCase()}`);
    } catch (err) { aviso(err.message, true); s.value = u.rol; }
  }));
}

/* ---------------------------------------------------------------------
   Enrutador
   --------------------------------------------------------------------- */
const RUTAS = [
  [/^\/$/, vistaInicio, 'inicio'],
  [/^\/buscar$/, vistaBuscar, 'diccionario'],
  [/^\/diccionario(?:\/(\d+))?$/, vistaDiccionario, 'diccionario'],
  [/^\/palabra\/(\d+)$/, vistaPalabra, 'diccionario'],
  [/^\/traductor$/, vistaTraductor, 'traductor'],
  [/^\/lenguas$/, vistaLenguas, 'lenguas'],
  [/^\/lengua\/(\d+)$/, vistaLengua, 'lenguas'],
  [/^\/pueblos$/, vistaPueblos, 'pueblos'],
  [/^\/pueblo\/(\d+)$/, vistaPueblo, 'pueblos'],
  [/^\/ingresar$/, vistaIngresar, ''],
  [/^\/registro$/, vistaRegistro, ''],
  [/^\/cuenta$/, vistaCuenta, ''],
  [/^\/agregar$/, vistaAgregar, ''],
  [/^\/usuarios$/, vistaUsuarios, ''],
];

async function enrutar() {
  const h = location.hash.slice(1) || '/';
  const [ruta, qs] = h.split('?');
  const params = new URLSearchParams(qs || '');
  const encontrada = RUTAS.find(([re]) => re.test(ruta));

  document.getElementById('navPrincipal').classList.remove('abierta');
  document.querySelectorAll('.nav a').forEach((a) => a.classList.toggle('activo', !!encontrada && a.dataset.seccion === encontrada[2]));
  window.scrollTo(0, 0);

  if (!encontrada) {
    $app.innerHTML = '<div class="seccion"><div class="vacio">Página no encontrada. <a href="#/">Volver al inicio</a></div></div>';
    return;
  }
  const [re, vista] = encontrada;
  $app.innerHTML = '<p class="cargando">Cargando…</p>';
  try {
    await vista(params, ...ruta.match(re).slice(1));
  } catch (err) {
    if (err.status === 401) {
      estado.usuario = null;
      pintarCuenta();
      return ir('/ingresar?volver=' + encodeURIComponent(h));
    }
    $app.innerHTML = `<div class="seccion"><div class="vacio">${err.status === 404 ? 'No encontramos lo que buscas.' : 'Ocurrió un problema al cargar la página.'}
      <br><small>${esc(err.message)}</small><br><a href="#/">Volver al inicio</a></div></div>`;
  }
}

window.addEventListener('hashchange', enrutar);
cargarSesion().then(enrutar);
