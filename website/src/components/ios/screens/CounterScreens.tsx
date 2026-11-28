import { useEffect, useRef, useState, type ReactNode } from 'react';
import { Card, Glyph, MenuRow, SecondaryButton, SectionHeader } from '../AnchorUI';
import type { DetailParts } from './ListScreens';
import { useNav } from '../nav';
import { counterDetail, counterFacts, counterReasons, counterSavings, counterStreaks, counterUrges, longDate, longestPhrase, monthName, formatClock, demoNow, shortDate } from '../../../content/seed';

const DAY_MS = 86_400_000;
const TABS = ['Summary', 'Savings', 'Calendar', 'Urges', 'Reasons', 'Today'];

/** The counter's rings: seconds on the outside, then progress toward the next milestone, with the counter's name in the middle. */
function CounterRings({ seconds, dayProgress, name }: { seconds: number; dayProgress: number; name: string }) {
  const arc = (r: number, frac: number) => { const a = Math.max(0.0001, Math.min(frac, 0.9999)) * 2 * Math.PI - Math.PI / 2; const x = 67 + r * Math.cos(a), y = 67 + r * Math.sin(a); return `M 67 ${67 - r} A ${r} ${r} 0 ${frac > 0.5 ? 1 : 0} 1 ${x} ${y}`; };
  return (
    <svg className="au-rings" width="150" height="150" viewBox="0 0 134 134" aria-hidden="true">
      {[62, 54, 46, 38].map((r) => <circle key={r} cx="67" cy="67" r={r} fill="none" stroke="rgb(120 120 128 / 0.12)" strokeWidth="5" />)}
      <path d={arc(62, seconds / 60)} fill="none" stroke="var(--anchor-accent)" strokeWidth="5" strokeLinecap="round" />
      <path d={arc(46, dayProgress)} fill="none" stroke="var(--anchor-sage)" strokeWidth="5" strokeLinecap="round" />
      <circle cx="67" cy="67" r="27" fill="url(#au-disc)" />
      <defs><linearGradient id="au-disc" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stopColor="var(--anchor-accent)" stopOpacity="0.9" /><stop offset="1" stopColor="var(--anchor-accent)" stopOpacity="0.6" /></linearGradient></defs>
      <text x="67" y="65" textAnchor="middle" fontSize="8.5" fontWeight="600" fill="#fff">{name.split(' ')[0]}</text>
      <text x="67" y="75" textAnchor="middle" fontSize="8.5" fontWeight="600" fill="#fff">{name.split(' ').slice(1).join(' ')}</text>
    </svg>
  );
}

/** The six Summary pages, swiped sideways (or dragged with the mouse), with dots below. */
function SummaryPager({ name, goTo }: { name: string; goTo: (tab: string) => void }) {
  const nav = useNav();
  const [showLongest, setShowLongest] = useState(false);
  const c = counterDetail(name);
  const f = counterFacts(name);
  const ref = useRef<HTMLDivElement>(null);
  const [page, setPage] = useState(0);
  const [mounted] = useState(() => Date.now());
  const [now, setNow] = useState(() => Date.now());
  useEffect(() => { const id = window.setInterval(() => setNow(Date.now()), 1000); return () => window.clearInterval(id); }, []);
  const drag = useRef<{ x: number; left: number } | null>(null);
  if (!c || !f) return null;
  const elapsed = c.days * DAY_MS + (now - mounted);
  const days = Math.floor(elapsed / DAY_MS), hours = Math.floor(elapsed / 3_600_000) % 24, minutes = Math.floor(elapsed / 60_000) % 60, seconds = Math.floor(elapsed / 1000) % 60;
  const today = f.today;
  const cells = f.monthCells(today.getFullYear(), today.getMonth());
  const grid = [...cells, ...Array.from({ length: 42 - cells.length }, () => ({ day: null, state: 'outside' as const }))];
  const monthLabel = monthName(today.getFullYear(), today.getMonth()).split(' ')[0];
  const start = f.currentStart ?? today;
  const clock = formatClock(demoNow());
  const pages: ReactNode[] = [
    <>
      <div className="au-subheadline au-secondary au-center">Time on this run</div>
      <Card>
        <div className="au-counter">
          <div className="au-counter-nums">
            {[[days, 'days', 'var(--anchor-sage)'], [hours, 'hours', 'color-mix(in srgb, var(--anchor-accent) 40%, var(--anchor-sage))'], [minutes, 'minutes', 'color-mix(in srgb, var(--anchor-accent) 70%, var(--anchor-sage))'], [seconds, 'seconds', 'var(--anchor-accent)']].map(([v, label, color]) => (
              <div key={String(label)} className="au-counter-row"><span className="au-counter-num" style={{ color: String(color) }}>{v}</span><span className="au-subheadline au-secondary">{label}</span></div>
            ))}
          </div>
          <CounterRings seconds={seconds} dayProgress={c.days / c.next} name={c.name} />
        </div>
      </Card>
    </>,
    <>
      <div className="au-subheadline au-secondary au-center">Progress this month</div>
      <Card>
        <div className="au-sum">
          <div className="au-sum-big">{f.monthCount(today.getFullYear(), today.getMonth())}</div>
          <div className="au-subheadline au-secondary">Days · {monthLabel}</div>
          <div className="au-dotgrid" aria-hidden="true">{grid.map((x, i) => <i key={i} className={`au-dg au-dg-${x.state}`}>{x.state === 'slip' && <Glyph name="xmark" size={11} weight={2.6} />}</i>)}</div>
          <button type="button" className="au-linkplain au-accent-text" onClick={() => goTo('Calendar')}>View full calendar</button>
        </div>
      </Card>
    </>,
    <>
      <div className="au-subheadline au-secondary au-center">Total days</div>
      <Card>
        <div className="au-sum">
          <div className="au-sum-big">{f.total}</div>
          <div className="au-subheadline au-secondary">Days overall</div>
          <div className="au-sumrows">
            {[['Whole weekends', String(f.weekends)], ['Fresh starts', String(f.freshStarts)], ['First started', shortDate(f.firstStarted)]].map(([k, v]) => <div key={k} className="au-sumrow"><span>{k}</span><b>{v}</b></div>)}
          </div>
        </div>
      </Card>
    </>,
    <>
      {(() => {
        const streaks = counterStreaks(name);
        const longestDays = Math.max(0, ...streaks.map((s) => Math.floor(s.length / DAY_MS)));
        const isBest = f.days >= longestDays && f.days > 0;
        const phrase = longestPhrase(streaks);
        return (
          <>
            <div className="au-subheadline au-secondary au-center">{showLongest ? 'Streak record' : 'Current run'}</div>
            <Card>
              <div className="au-sum au-sum-run">
                {showLongest ? (
                  <>
                    <div className="au-sum-title">{isBest ? 'Your longest yet' : 'A new streak'}</div>
                    <div className="au-subheadline au-secondary">{isBest ? "That's your longest streak so far." : `Your best streak is still ${phrase}.`}</div>
                    <div className="au-record"><div className="au-sumrow"><span>Personal best</span><b>{phrase}</b></div><div className="au-record-bar"><i style={{ width: `${Math.min(1, f.days / Math.max(longestDays, 1)) * 100}%` }} /></div></div>
                  </>
                ) : (
                  <>
                    <div className="au-sum-title">A run in progress</div>
                    <div className="au-caption au-secondary">Your longest run is hidden. <button type="button" className="au-linkplain au-small" onClick={() => setShowLongest(true)}>Show it</button></div>
                  </>
                )}
                <button type="button" className="au-linkplain au-accent-text au-small" onClick={() => nav.push(`streaks::${name}`)}>View streak history</button>
                <div className="au-sumrows"><div className="au-sumrow"><span>Current start date</span><b>{shortDate(start)}</b></div></div>
              </div>
            </Card>
          </>
        );
      })()}
    </>,
    <>
      <div className="au-subheadline au-secondary au-center">My streak is</div>
      <Card><div className="au-sum au-sum-streak"><div className="au-streak-num">{f.days}</div><div className="au-streak-unit">{f.days === 1 ? 'day' : 'days'}</div></div></Card>
    </>,
    <>
      <div className="au-subheadline au-secondary au-center">My start date</div>
      <Card><div className="au-sum au-sum-start"><div className="au-start-date">{longDate(start)}</div><div className="au-caption au-secondary">{clock}</div></div></Card>
    </>,
  ];
  return (
    <>
      <div
        className="au-pager" ref={ref}
        onScroll={(e) => setPage(Math.round(e.currentTarget.scrollLeft / e.currentTarget.clientWidth))}
        onPointerDown={(e) => { if (e.pointerType === 'mouse') { drag.current = { x: e.clientX, left: e.currentTarget.scrollLeft }; e.currentTarget.style.scrollSnapType = 'none'; } }}
        onPointerMove={(e) => { if (drag.current) e.currentTarget.scrollLeft = drag.current.left - (e.clientX - drag.current.x); }}
        onPointerUp={(e) => { if (!drag.current) return; const el = e.currentTarget; drag.current = null; el.style.scrollSnapType = ''; el.scrollTo({ left: Math.round(el.scrollLeft / el.clientWidth) * el.clientWidth, behavior: 'smooth' }); }}
        onPointerLeave={(e) => { if (!drag.current) return; const el = e.currentTarget; drag.current = null; el.style.scrollSnapType = ''; el.scrollTo({ left: Math.round(el.scrollLeft / el.clientWidth) * el.clientWidth, behavior: 'smooth' }); }}
      >
        {pages.map((p, i) => <div key={i} className="au-page">{p}</div>)}
      </div>
      <div className="au-dots">{pages.map((_, i) => <i key={i} className={i === page ? 'on' : ''} />)}</div>
    </>
  );
}

function SavingsTab({ name }: { name: string }) {
  const s = counterSavings(name);
  if (!s) return null;
  return (
    <>
      <Card><div className="au-sum au-sum-save"><div className="au-subheadline au-secondary">Money not spent</div><div className="au-save-big">{s.total}</div><div className="au-caption au-secondary">{s.over}</div></div></Card>
      <Card><div className="au-sumrows au-sumrows-flush">{s.rows.map(([k, v]) => <div key={k} className="au-sumrow"><span>{k}</span><b>{v}</b></div>)}</div></Card>
      <div className="au-center-row"><button type="button" className="au-linkplain au-secondary au-gearlink"><Glyph name="gearshape" size={15} weight={1.8} />Savings settings</button></div>
    </>
  );
}

function CalendarTab({ name }: { name: string }) {
  const nav = useNav();
  const f = counterFacts(name);
  const [offset, setOffset] = useState(0);
  if (!f) return null;
  const base = new Date(f.today.getFullYear(), f.today.getMonth() + offset, 1);
  const cells = f.monthCells(base.getFullYear(), base.getMonth());
  const rowsOfSeven = Array.from({ length: cells.length / 7 }, (_, r) => cells.slice(r * 7, r * 7 + 7));
  const isBar = (x?: { state: string; day: number | null }) => !!x && x.day !== null && (x.state === 'sober' || x.state === 'today');
  return (
    <>
      <Card>
        <div className="au-cal">
          <div className="au-cal-head">
            <button type="button" aria-label="Previous month" onClick={() => setOffset(offset - 1)}><Glyph name="chevron.left" size={18} weight={2.4} /></button>
            <b>{monthName(base.getFullYear(), base.getMonth())}</b>
            <button type="button" aria-label="Next month" disabled={offset >= 0} onClick={() => setOffset(offset + 1)}><Glyph name="chevron.right" size={18} weight={2.4} /></button>
          </div>
          <div className="au-cal-week">{['M', 'Tu', 'W', 'Th', 'F', 'Sa', 'Su'].map((d) => <span key={d}>{d}</span>)}</div>
          {rowsOfSeven.map((row, r) => (
            <div key={r} className="au-cal-row">
              {row.map((x, i) => (
                <span key={i} className={`au-cal-day${isBar(x) ? ' bar' : ''}${isBar(x) && !isBar(row[i - 1]) ? ' l' : ''}${isBar(x) && !isBar(row[i + 1]) ? ' r' : ''}${x.state === 'slip' ? ' slip' : ''}`}>
                  {x.day !== null && (x.state === 'slip' ? <i className="au-cal-ring"><span>{x.day}</span><Glyph name="xmark" size={8} weight={3} /></i> : <span>{x.day}</span>)}
                </span>
              ))}
            </div>
          ))}
        </div>
      </Card>
      <div className="au-center-row"><span className="au-cal-pill">{f.monthCount(base.getFullYear(), base.getMonth())} days this month</span></div>
      <div className="au-legend"><span><i className="au-dot-sage" />Day counted</span><span><i className="au-dot-ring" />Started again</span></div>
      <Card onClick={() => nav.push(`streaks::${name}`)}><div className="au-listcard"><span className="au-primary-text"><Glyph name="doc.plaintext" size={20} weight={1.8} /></span><span className="au-body au-grow">Streaks</span><span className="au-tertiary"><Glyph name="chevron.right" size={20} weight={2.8} /></span></div></Card>
    </>
  );
}

function UrgesTab({ name }: { name: string }) {
  const nav = useNav();
  const u = counterUrges(name);
  if (!u) return null;
  return (
    <>
      <Card>
        <div className="au-urge-stats">
          {[[u.week, 'This week'], [u.month, 'This month'], [u.all, 'All time']].map(([n, l]) => <div key={String(l)}><b>{n}</b><span>{l}</span></div>)}
        </div>
        <div className="au-urge-chart" aria-hidden="true">{u.chart.map((n, i) => <i key={i} className={n > 0 ? 'on' : ''} style={n > 0 ? { height: Math.min(44, 26 + n * 16) } : undefined} />)}</div>
      </Card>
      <div className="au-center-row"><SecondaryButton onClick={() => nav.present('logurge')}><Glyph name="plus" size={16} weight={2.4} />Log an urge</SecondaryButton></div>
      <Card><MenuRow icon="wind" title="Ride one out now" subtitle="A timer, your reasons and your grounding tools" tint="sage" /></Card>
      {u.groups.map((g) => (
        <div key={g.heading} className="au-stack-8">
          <div className="au-urge-day">{g.heading}</div>
          {g.items.map((it, i) => (
            <Card key={i}>
              <div className="au-urge-row">
                <div className="au-urge-top"><span className="au-urge-time">{it.time}</span><span className="au-urge-chip">{it.strength}</span></div>
                {it.note && <span className="au-caption au-secondary">{it.note}</span>}
              </div>
            </Card>
          ))}
        </div>
      ))}
      <div style={{ height: 80 }} />
    </>
  );
}

function ReasonsTab() {
  const r = counterReasons();
  return (
    <>
      <Card><div className="au-stack-8"><SectionHeader icon="heart.fill" title="Who I'm doing this for" />{r.people.map((p) => <div key={p} className="au-body">{p}</div>)}</div></Card>
      <Card><div className="au-stack-8"><SectionHeader icon="star.fill" title="Why it matters to me" />{r.reasons.map((p) => <div key={p} className="au-body">{p}</div>)}</div></Card>
      <div className="au-center-row"><SecondaryButton><Glyph name="pencil" size={16} weight={2} />Edit your reasons</SecondaryButton></div>
    </>
  );
}

/** The tab strip scrolls sideways; the chosen tab is brought into view so you can always see which one it is. */
function TabStrip({ tab, onTab }: { tab: string; onTab: (t: string) => void }) {
  const ref = useRef<HTMLDivElement>(null);
  useEffect(() => {
    const row = ref.current, chip = row?.querySelector<HTMLElement>('.au-tabchip-on');
    if (!row || !chip) return;
    const over = chip.offsetLeft + chip.offsetWidth - (row.scrollLeft + row.clientWidth - 16);
    if (over > 0) row.scrollTo({ left: row.scrollLeft + over, behavior: 'smooth' });
    else if (chip.offsetLeft - 16 < row.scrollLeft) row.scrollTo({ left: Math.max(0, chip.offsetLeft - 16), behavior: 'smooth' });
  }, [tab]);
  return <div className="au-tabsrow" ref={ref}>{TABS.map((t) => <button key={t} type="button" className={`au-tabchip${t === tab ? ' au-tabchip-on' : ''}`} onClick={() => onTab(t)}>{t}</button>)}</div>;
}

/** A counter's detail screen: a tab strip (Summary, Savings, Calendar, Urges, Reasons) over the page for the chosen tab. */
export function useCounter(name?: string): DetailParts {
  const nav = useNav();
  const c = counterDetail(name ?? '');
  const [tab, setTab] = useState('Summary');
  const summary = tab === 'Summary';
  return {
    title: c?.name ?? 'Counter', toolbar: { trailing: ['questionmark.circle', 'gearshape'] }, inset: summary ? 0 : 10,
    pinned: <TabStrip tab={tab} onTab={setTab} />,
    body: !c ? null : (
      <>
        {tab === 'Summary' && (
          <>
            <SummaryPager name={c.name} goTo={setTab} />
            <div className="au-actions">
              <button type="button"><Glyph name="square.and.arrow.up" size={26} weight={1.6} />Share</button>
              <button type="button" onClick={() => nav.present('logurge')}><Glyph name="waveform" size={26} weight={1.6} />Log urge</button>
              <button type="button"><Glyph name="arrow.counterclockwise" size={26} weight={1.6} />Start again</button>
            </div>
          </>
        )}
        {tab === 'Savings' && <SavingsTab name={c.name} />}
        {tab === 'Calendar' && <CalendarTab name={c.name} />}
        {tab === 'Urges' && <UrgesTab name={c.name} />}
        {tab === 'Reasons' && <ReasonsTab />}
        {tab === 'Today' && (
          <Card>
            <div className="au-stack-4">
              <button type="button" className="au-rowbtn" onClick={() => nav.push(`pledge::${c.name}`)}><MenuRow icon="hand.raised.fill" title="Today's pledge" subtitle="Who you're doing this for, and a moment to choose today" /></button>
              <div className="au-divider" role="separator" />
              <button type="button" className="au-rowbtn" onClick={() => nav.push(`review::${c.name}`)}><MenuRow icon="moon.stars.fill" title="Evening review" subtitle="A few optional words about today" tint="sage" /></button>
            </div>
          </Card>
        )}
      </>
    ),
  };
}
