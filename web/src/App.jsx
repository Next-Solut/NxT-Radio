import React, { useEffect, useState, useCallback } from 'react';
import { Radio, Star, Settings, Users, Lock, Volume2, ArrowLeft, Trash2, Hash } from 'lucide-react';

const RES = typeof GetParentResourceName === 'function' ? GetParentResourceName() : 'NxT-Radio';
const post = (name, data = {}) =>
  fetch(`https://${RES}/${name}`, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify(data)
  }).catch(() => {});

const ACCENTS = ['#7be819', '#22d3ee', '#a855f7', '#f59e0b', '#f4f4f6'];

let audioCtx;
function beep(freq = 720, dur = 0.05, enabled = true) {
  if (!enabled) return;
  try {
    audioCtx = audioCtx || new (window.AudioContext || window.webkitAudioContext)();
    const o = audioCtx.createOscillator();
    const g = audioCtx.createGain();
    o.frequency.value = freq;
    g.gain.setValueAtTime(0.045, audioCtx.currentTime);
    g.gain.exponentialRampToValueAtTime(0.0001, audioCtx.currentTime + dur);
    o.connect(g);
    g.connect(audioCtx.destination);
    o.start();
    o.stop(audioCtx.currentTime + dur);
  } catch {}
}

export default function App() {
  const [open, setOpen] = useState(false);
  const [view, setView] = useState('main');
  const [freq, setFreq] = useState('1.0');
  const [connectedFreq, setConnectedFreq] = useState(null);
  const [minFreq, setMinFreq] = useState(1.0);
  const [maxFreq, setMaxFreq] = useState(999.9);
  const [volume, setVolume] = useState(50);
  const [presets, setPresets] = useState([]);
  const [members, setMembers] = useState([]);
  const [showHud, setShowHud] = useState(true);
  const [editHud, setEditHud] = useState(false);
  const [hudPos, setHudPos] = useState(() => {
    try { return JSON.parse(localStorage.getItem('nxt_radio_hudpos') || '{"x":18,"y":18}'); } catch { return { x: 18, y: 18 }; }
  });
  const [customName, setCustomName] = useState(() => localStorage.getItem('nxt_radio_name') || '');
  const [jammed, setJammed] = useState(false);
  const [scale, setScale] = useState(100);
  const [sfx, setSfx] = useState(true);
  const [accent, setAccent] = useState(() => localStorage.getItem('nxt_radio_accent') || '#7be819');
  const [favs, setFavs] = useState(() => {
    try { return JSON.parse(localStorage.getItem('nxt_radio_favs') || '[]'); } catch { return []; }
  });
  const [clock, setClock] = useState('00:00');

  useEffect(() => {
    document.documentElement.style.setProperty('--accent', accent);
    document.documentElement.style.setProperty('--accent-soft', `${accent}29`);
    localStorage.setItem('nxt_radio_accent', accent);
  }, [accent]);

  useEffect(() => {
    const tick = () => {
      const d = new Date();
      setClock(`${String(d.getHours()).padStart(2, '0')}:${String(d.getMinutes()).padStart(2, '0')}`);
    };
    tick();
    const id = setInterval(tick, 30000);
    return () => clearInterval(id);
  }, []);

  useEffect(() => {
    const onMsg = ({ data }) => {
      if (!data) return;
      if (data.action === 'open') {
        setMinFreq(data.minFreq ?? 1.0);
        setMaxFreq(data.maxFreq ?? 999.9);
        if (data.freq) setFreq(Number(data.freq).toFixed(1));
        setConnectedFreq(data.freq || null);
        setVolume(data.volume ?? 50);
        setPresets(data.presets || []);
        if (typeof data.showList === 'boolean') setShowHud(data.showList);
        setOpen(true);
      } else if (data.action === 'close') {
        setOpen(false);
      } else if (data.action === 'status') {
        setConnectedFreq(data.freq || null);
        if (!data.freq) setMembers([]);
      } else if (data.action === 'members') {
        setMembers(data.members || []);
      } else if (data.action === 'jammed') {
        setJammed(!!data.jammed);
      }
    };
    window.addEventListener('message', onMsg);
    return () => window.removeEventListener('message', onMsg);
  }, []);

  useEffect(() => {
    const onKey = (e) => {
      if (e.key === 'Escape' && open) post('close');
    };
    window.addEventListener('keydown', onKey);
    return () => window.removeEventListener('keydown', onKey);
  }, [open]);

  const handleVolume = useCallback((v) => {
    const num = Math.max(0, Math.min(100, Number(v) || 0));
    setVolume(num);
    post('setVolume', { volume: num });
  }, []);

  const stepFreq = (delta) => {
    const next = Math.max(minFreq, Math.min(maxFreq, Math.round(((parseFloat(freq) || minFreq) + delta) * 10) / 10));
    setFreq(next.toFixed(1));
    beep(delta > 0 ? 680 : 560, 0.03, sfx);
  };

  const toggleConnect = () => {
    if (connectedFreq) {
      beep(340, 0.08, sfx);
      post('leave');
    } else {
      beep(860, 0.07, sfx);
      post('join', { freq: parseFloat(freq) });
    }
  };

  const addFav = () => {
    const f = parseFloat(freq);
    if (!f || favs.includes(f)) return;
    const next = [...favs, f];
    setFavs(next);
    localStorage.setItem('nxt_radio_favs', JSON.stringify(next));
    beep(780, 0.05, sfx);
  };

  const removeFav = (f) => {
    const next = favs.filter((x) => x !== f);
    setFavs(next);
    localStorage.setItem('nxt_radio_favs', JSON.stringify(next));
  };

  const startHudDrag = (e) => {
    if (!editHud) return;
    const startX = e.clientX;
    const startY = e.clientY;
    const initX = hudPos.x;
    const initY = hudPos.y;
    const onMove = (ev) => {
      const next = {
        x: Math.max(8, initX - (ev.clientX - startX)),
        y: Math.max(8, initY + (ev.clientY - startY))
      };
      setHudPos(next);
    };
    const onUp = () => {
      window.removeEventListener('mousemove', onMove);
      window.removeEventListener('mouseup', onUp);
      setHudPos((cur) => { localStorage.setItem('nxt_radio_hudpos', JSON.stringify(cur)); return cur; });
    };
    window.addEventListener('mousemove', onMove);
    window.addEventListener('mouseup', onUp);
  };

  return (
    <>
      {showHud && ((connectedFreq && members.length > 0) || editHud) && (
        <div
          className="member-hud"
          style={{ right: hudPos.x, top: hudPos.y, cursor: editHud ? 'grab' : 'default', borderColor: editHud ? 'var(--accent)' : undefined }}
          onMouseDown={startHudDrag}
        >
          <div className="mh-head">
            <span>{jammed ? 'JAMMED' : `${Number(connectedFreq || 1).toFixed(1)} MHz`}</span>
            <span>{editHud ? 'DRAG' : members.length}</span>
          </div>
          {members.length === 0 ? (
            <div className="mh-item"><span className="mh-dot" /><span>{customName || 'Vorschau'}</span></div>
          ) : members.map((m) => (
            <div className="mh-item" key={m.src}>
              <span className="mh-dot" />
              <span>{m.name}</span>
            </div>
          ))}
        </div>
      )}

      {open && (
        <div className="wrap">
          <div className="device" style={{ transform: `scale(${scale / 100})` }}>
            <div className="device-top">
              <div className="antenna" />
              <div className={`top-led ${connectedFreq ? 'on' : ''}`} />
              <div className="knob" />
            </div>

            <div className="body">
              <div className="earpiece" />
              <div className="screen">
                <div className="statusbar">
                  <span>{clock}</span>
                  <div className="sb-icons">
                    <div className="sig">
                      <i style={{ height: 3 }} />
                      <i style={{ height: 5 }} />
                      <i style={{ height: 7 }} />
                      <i style={{ height: 9 }} />
                    </div>
                    <div className="bat"><b /></div>
                  </div>
                </div>

                {view === 'main' && (
                  <div className="view">
                    <div className="card">
                      <div className="lbl">Funkgeraet</div>
                      <div className="name-val">NxT Tactical Comms</div>
                    </div>

                    <div className="card">
                      <div className="chan-head">
                        <span className="lbl">Radio Channel</span>
                        <button className="icon-sq" onClick={addFav} title="Favorit speichern">
                          <Star size={13} />
                        </button>
                      </div>
                      <input
                        className="freq-input"
                        type="text"
                        inputMode="decimal"
                        value={freq}
                        onChange={(e) => setFreq(e.target.value.replace(/[^0-9.]/g, ''))}
                      />
                    </div>

                    <div className="status-row">
                      <div className="mini-btns">
                        <button className="icon-sq" title="Gesichert">
                          <Lock size={13} />
                        </button>
                        <button className="icon-sq" onClick={() => setView('members')} title="Mitglieder">
                          <Users size={13} />
                        </button>
                      </div>
                      <div className={`conn-state ${connectedFreq ? 'on' : ''}`}>
                        <span>{connectedFreq ? 'Connected' : 'Offline'}</span>
                        <span className="conn-dot" />
                      </div>
                    </div>

                    <div className="vol-row">
                      <Volume2 size={14} color="#b4bab4" />
                      <input type="range" min="0" max="100" value={volume} onChange={(e) => handleVolume(e.target.value)} />
                      <span className="vol-pct">{volume}%</span>
                    </div>

                    <button
                      className={`connect-btn ${connectedFreq ? 'disconnect' : ''}`}
                      onClick={toggleConnect}
                    >
                      {connectedFreq ? 'Disconnect' : 'Connect'}
                    </button>
                  </div>
                )}

                {view === 'numpad' && (
                  <div className="view">
                    <div className="sub-head">
                      <button className="back-btn" onClick={() => setView('main')}><ArrowLeft size={16} /></button>
                      <span>Numpad</span>
                    </div>
                    <div className="numpad-display">{freq || '0'}</div>
                    <div className="numpad-grid">
                      {['1', '2', '3', '4', '5', '6', '7', '8', '9', '.', '0', '⌫'].map((key) => (
                        <button
                          key={key}
                          className="num-btn"
                          onClick={() => {
                            beep(key === '⌫' ? 420 : 660, 0.03, sfx);
                            if (key === '⌫') {
                              setFreq((prev) => String(prev || '').slice(0, -1));
                            } else if (key === '.') {
                              setFreq((prev) => (String(prev).includes('.') ? prev : `${prev || '0'}.`));
                            } else {
                              setFreq((prev) => (prev === '0' ? key : `${prev}${key}`.slice(0, 6)));
                            }
                          }}
                        >
                          {key}
                        </button>
                      ))}
                    </div>
                    <div style={{ display: 'grid', gridTemplateColumns: '1fr 2fr', gap: 7 }}>
                      <button className="btn btn-sm" onClick={() => { setFreq(''); beep(360, 0.04, sfx); }}>Clear</button>
                      <button
                        className="connect-btn"
                        style={{ marginBottom: 0, padding: '8px' }}
                        onClick={() => {
                          const val = parseFloat(freq);
                          if (!isNaN(val)) {
                            setFreq(val.toFixed(1));
                            setView('main');
                            beep(860, 0.07, sfx);
                            post('join', { freq: val });
                          }
                        }}
                      >
                        Connect
                      </button>
                    </div>
                  </div>
                )}

                {view === 'members' && (
                  <div className="view">
                    <div className="sub-head">
                      <button className="back-btn" onClick={() => setView('main')}><ArrowLeft size={16} /></button>
                      <span>Members ({members.length})</span>
                    </div>
                    <div className="list-box">
                      {members.length === 0 ? (
                        <div className="list-row" style={{ color: '#8c948c' }}>Keine aktiven Teilnehmer</div>
                      ) : (
                        members.map((m) => (
                          <div className="list-row" key={m.src}>
                            <span>{m.name}</span>
                            <span className="mh-dot" />
                          </div>
                        ))
                      )}
                    </div>
                  </div>
                )}

                {view === 'fav' && (
                  <div className="view">
                    <div className="sub-head">
                      <button className="back-btn" onClick={() => setView('main')}><ArrowLeft size={16} /></button>
                      <span>Channels &amp; Favoriten</span>
                    </div>
                    <div className="list-box">
                      {presets.map((p) => (
                        <button
                          className="list-row preset-btn"
                          key={p.label}
                          onClick={() => {
                            setFreq(Number(p.freq).toFixed(1));
                            setView('main');
                            beep(760, 0.05, sfx);
                            post('join', { freq: Number(p.freq) });
                          }}
                        >
                          <span>{p.label}</span>
                          <strong style={{ color: 'var(--accent)' }}>{Number(p.freq).toFixed(1)}</strong>
                        </button>
                      ))}
                      {favs.map((f) => (
                        <div className="list-row" key={`fav-${f}`}>
                          <span style={{ cursor: 'pointer' }} onClick={() => { setFreq(Number(f).toFixed(1)); setView('main'); post('join', { freq: f }); }}>
                            ★ {Number(f).toFixed(1)} MHz
                          </span>
                          <button className="icon-sq" onClick={() => removeFav(f)}><Trash2 size={12} /></button>
                        </div>
                      ))}
                    </div>
                  </div>
                )}

                {view === 'settings' && (
                  <div className="view">
                    <div className="sub-head">
                      <button className="back-btn" onClick={() => setView('main')}><ArrowLeft size={16} /></button>
                      <span>Settings</span>
                    </div>
                    <div className="card">
                      <div className="lbl">Scale ({scale}%)</div>
                      <input type="range" min="80" max="120" value={scale} onChange={(e) => setScale(Number(e.target.value))} style={{ width: '100%', accentColor: 'var(--accent)' }} />
                    </div>
                    <div className="card">
                      <div className="lbl">Lautstaerke ({volume}%)</div>
                      <input type="range" min="0" max="100" value={volume} onChange={(e) => handleVolume(e.target.value)} style={{ width: '100%', accentColor: 'var(--accent)' }} />
                    </div>
                    <div className="card">
                      <div className="lbl">Eigener Name / Callsign</div>
                      <input
                        type="text"
                        placeholder="z.B. 10-4 | Max"
                        value={customName}
                        onChange={(e) => {
                          const val = e.target.value;
                          setCustomName(val);
                          localStorage.setItem('nxt_radio_name', val);
                        }}
                        onBlur={() => post('setName', { name: customName })}
                        style={{ width: '100%', background: '#0e100e', border: '1px solid #262b26', borderRadius: 6, padding: '6px 8px', color: '#fff', fontSize: 12, outline: 'none' }}
                      />
                    </div>
                    <div className="card toggle-row">
                      <span>Member HUD</span>
                      <button className={`toggle-btn ${showHud ? 'on' : ''}`} onClick={() => setShowHud(!showHud)}>{showHud ? 'ON' : 'OFF'}</button>
                    </div>
                    <div className="card toggle-row">
                      <span>HUD verschieben</span>
                      <button className={`toggle-btn ${editHud ? 'on' : ''}`} onClick={() => setEditHud(!editHud)}>{editHud ? 'AKTIV' : 'AUS'}</button>
                    </div>
                    <div className="card toggle-row">
                      <span>Tastentoene</span>
                      <button className={`toggle-btn ${sfx ? 'on' : ''}`} onClick={() => setSfx(!sfx)}>{sfx ? 'ON' : 'OFF'}</button>
                    </div>
                    <div className="card">
                      <div className="lbl">Akzentfarbe</div>
                      <div className="swatches">
                        {ACCENTS.map((c) => (
                          <div
                            key={c}
                            className={`swatch ${accent === c ? 'active' : ''}`}
                            style={{ background: c }}
                            onClick={() => { setAccent(c); beep(700, 0.04, sfx); }}
                          />
                        ))}
                      </div>
                    </div>
                  </div>
                )}

                <div className="circle-nav">
                  <button className={`c-btn ${view === 'main' ? 'active' : ''}`} onClick={() => setView('main')}><Radio size={15} /></button>
                  <button className={`c-btn ${view === 'numpad' ? 'active' : ''}`} onClick={() => setView('numpad')} title="Numpad"><Hash size={15} /></button>
                  <button className={`c-btn ${view === 'fav' ? 'active' : ''}`} onClick={() => setView('fav')}><Star size={15} /></button>
                  <button className={`c-btn ${view === 'settings' ? 'active' : ''}`} onClick={() => setView('settings')}><Settings size={15} /></button>
                </div>
              </div>

              <div className="brand-foot">NXT-RADIO</div>
              <div className="hw-btns">
                <div className="hw-btn" onClick={() => stepFreq(-0.1)} title="-0.1 MHz" />
                <div className="hw-btn" onClick={() => post('close')} title="Schliessen" />
                <div className="hw-btn" onClick={() => stepFreq(0.1)} title="+0.1 MHz" />
              </div>
              <div className="grille" />
            </div>
          </div>
        </div>
      )}
    </>
  );
}
