const RES = typeof GetParentResourceName === 'function' ? GetParentResourceName() : 'FearX-HudV2';
const $ = (id) => document.getElementById(id);
const CIRC = 226.195;

const STATUS_ICONS = {
    health: { vb: '0 0 512 512', d: 'M47.6 300.4L228.3 469.1c7.5 7 17.4 10.9 27.7 10.9s20.2-3.9 27.7-10.9L464.4 300.4c30.4-28.3 47.6-68 47.6-109.5v-5.8c0-69.9-50.5-129.5-119.4-141C347 36.5 300.6 51.4 268 84L256 96 244 84c-32.6-32.6-79-47.5-124.6-39.9C50.5 55.6 0 115.2 0 185.1v5.8c0 41.5 17.2 81.2 47.6 109.5z' },
    voice: { vb: '0 0 384 512', d: 'M192 0C139 0 96 43 96 96l0 160c0 53 43 96 96 96s96-43 96-96l0-160c0-53-43-96-96-96zM64 216c0-13.3-10.7-24-24-24s-24 10.7-24 24l0 40c0 89.1 66.2 162.7 152 174.4l0 33.6-48 0c-13.3 0-24 10.7-24 24s10.7 24 24 24l72 0 72 0c13.3 0 24-10.7 24-24s-10.7-24-24-24l-48 0 0-33.6c85.8-11.7 152-85.3 152-174.4l0-40c0-13.3-10.7-24-24-24s-24 10.7-24 24l0 40c0 70.7-57.3 128-128 128s-128-57.3-128-128l0-40z' },
    armor: { vb: '0 0 512 512', d: 'M256 0c4.6 0 9.2 1 13.4 2.9L457.7 82.8c22 9.3 38.4 31 38.3 57.2c-.5 99.2-41.3 280.7-213.6 363.2c-16.7 8-36.1 8-52.8 0C57.3 420.7 16.5 239.2 16 140c-.1-26.2 16.3-47.9 38.3-57.2L242.7 2.9C246.8 1 251.4 0 256 0z' },
    hunger: { vb: '0 0 512 512', d: 'M61.1 224C45 224 32 211 32 194.9c0-1.9 .2-3.7 .6-5.6C37.9 168.3 78.8 32 256 32s218.1 136.3 223.4 157.3c.5 1.9 .6 3.7 .6 5.6c0 16.1-13 29.1-29.1 29.1L61.1 224zM144 128a16 16 0 1 0 -32 0 16 16 0 1 0 32 0zm240 16a16 16 0 1 0 0-32 16 16 0 1 0 0 32zM272 96a16 16 0 1 0 -32 0 16 16 0 1 0 32 0zM16 304c0-26.5 21.5-48 48-48l384 0c26.5 0 48 21.5 48 48s-21.5 48-48 48L64 352c-26.5 0-48-21.5-48-48zm16 96c0-8.8 7.2-16 16-16l416 0c8.8 0 16 7.2 16 16l0 16c0 35.3-28.7 64-64 64L96 480c-35.3 0-64-28.7-64-64l0-16z' },
    thirst: { vb: '0 0 384 512', d: 'M192 512C86 512 0 426 0 320C0 228.8 130.2 57.7 166.6 11.7C172.6 4.2 181.5 0 191.1 0l1.8 0c9.6 0 18.5 4.2 24.5 11.7C253.8 57.7 384 228.8 384 320c0 106-86 192-192 192zM96 336c0-8.8-7.2-16-16-16s-16 7.2-16 16c0 61.9 50.1 112 112 112c8.8 0 16-7.2 16-16s-7.2-16-16-16c-44.2 0-80-35.8-80-80z' }
};

let cfg = null;
const circles = {};
let segs = [];

const svgIcon = (icon) => icon ? `<svg viewBox="${icon.vb}"><path d="${icon.d}"/></svg>` : '';
const money = (v) => {
    const n = Math.floor(v || 0);
    return (n < 0 ? '-$' : '$') + Math.abs(n).toLocaleString('en-US');
};

const setScale = () => document.documentElement.style.setProperty('--s', (window.innerHeight / 1080) * (cfg && cfg.scale || 1));
setScale();
window.addEventListener('resize', setScale);

function init(c) {
    cfg = c;
    setScale();
    document.documentElement.style.setProperty('--accent', c.accent);
    document.documentElement.style.setProperty('--icon', c.iconColor);
    document.documentElement.style.setProperty('--dc-icon', c.accent.toLowerCase() === '#ffffff' ? '#1a1a1a' : '#ffffff');

    const st = $('status');
    st.innerHTML = '';
    for (const key of c.order) {
        const el = document.createElement('div');
        el.className = 'st';
        el.id = 'st-' + key;
        el.innerHTML =
            `<div class="disc"></div>` +
            `<svg class="ring" viewBox="0 0 96 96">` +
            `<circle class="track" cx="48" cy="48" r="36"/>` +
            `<circle class="fill" cx="48" cy="48" r="36" style="stroke:${c.colors[key] || '#fff'}"/>` +
            `</svg><div class="ic">${svgIcon(STATUS_ICONS[key])}</div>`;
        st.appendChild(el);
        circles[key] = { el, fill: el.querySelector('.fill') };
    }

    const logo = $('logo');
    if (c.logo && c.logo.enabled && c.logo.image) {
        document.documentElement.style.setProperty('--logo-size', c.logo.size + 'px');
        logo.className = 'logo-' + (c.logo.position || 'top-right');
        logo.onerror = () => logo.classList.add('hidden');
        logo.onload = () => {
            if (c.logo.position === 'top-right') {
                $('info').style.top = `calc(${24 + c.logo.size + 14}px * var(--s))`;
            }
        };
        logo.src = c.logo.image;
    } else {
        logo.classList.add('hidden');
    }

    $('dc-prefix').textContent = c.discordPrefix;
    $('dc-name').textContent = c.discordName;
    $('speed-unit').textContent = c.speed.unit.toUpperCase();

    const bar = $('speed-bar');
    bar.innerHTML = '';
    segs = [];
    for (let i = 0; i < c.speed.segments; i++) {
        const s = document.createElement('div');
        s.className = 'seg';
        bar.appendChild(s);
        segs.push(s);
    }
}

function setStatus(key, pct) {
    const c = circles[key];
    if (!c) return;
    const p = Math.max(0, Math.min(100, pct || 0));
    c.fill.style.strokeDashoffset = CIRC * (1 - p / 100);
    c.fill.style.opacity = p < 1 ? '0' : '1';
    if (cfg.hideWhenFull && cfg.hideWhenFull[key]) c.el.classList.toggle('off', p >= 99.5);
}

function tick(d) {
    if (!cfg) return;
    $('hud').classList.toggle('hide', !d.visible);
    setStatus('health', d.health);
    setStatus('armor', d.armor);
    setStatus('hunger', d.hunger);
    setStatus('thirst', d.thirst);
    setStatus('voice', d.talking ? 100 : 33);

    const others = cfg.order.filter((k) => k !== 'voice' && circles[k] && !circles[k].el.classList.contains('off'));
    const half = Math.floor(others.length / 2);
    others.forEach((k, i) => { circles[k].el.style.order = i < half ? i : i + 1; });
    if (circles.voice) circles.voice.el.style.order = half;

    $('row-ammo').classList.toggle('hidden', !d.showAmmo);
    if (d.showAmmo) $('val-ammo').textContent = `${d.clip} / ${d.reserve}`;

    const sp = $('speedo');
    if (d.showSpeed) {
        sp.classList.remove('hidden');
        $('speed-val').textContent = d.speed;
        const on = Math.min(segs.length, Math.round((d.speed / cfg.speed.max) * segs.length));
        for (let i = 0; i < segs.length; i++) segs[i].classList.toggle('on', i < on);
    } else {
        sp.classList.add('hidden');
    }
}

function infoUpdate(d) {
    const panel = $('info');
    if (!d.loaded) {
        panel.classList.add('hidden');
        return;
    }
    panel.classList.remove('hidden');
    $('val-cash').textContent = money(d.cash);
    $('val-bank').textContent = money(d.bank);
    $('val-job').textContent = d.job || '';
    $('val-gang').textContent = d.gang || cfg.noGangText;
}

window.addEventListener('message', ({ data }) => {
    if (data.action === 'init') init(data.config);
    else if (data.action === 'tick') tick(data.data);
    else if (data.action === 'info') infoUpdate(data.data);
});

fetch(`https://${RES}/ready`, { method: 'POST', body: '{}' });
