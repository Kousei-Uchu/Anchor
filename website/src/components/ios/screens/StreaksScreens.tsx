import { useState } from 'react';
import { Card, Glyph, SecondaryButton, SectionHeader } from '../AnchorUI';
import type { DetailParts } from './ListScreens';
import { useNav } from '../nav';
import { counterReasons, counterSlips, counterStreaks, demoNow, formatClock, numericDate, shortDate } from '../../../content/seed';

/** RecoveryStreaksView: Streaks (each run with a bar for its length against the longest) and Times (how many times a slip happened on each day). */
export function useStreaks(name?: string): DetailParts {
  const nav = useNav();
  const [segment, setSegment] = useState(0);
  const streaks = counterStreaks(name ?? '');
  const slips = counterSlips(name ?? '');
  const now = demoNow();
  const longest = Math.max(1, ...streaks.map((s) => s.length));
  const best = streaks.length ? streaks.reduce((a, b) => (b.length > a.length ? b : a)) : null;
  const current = [...streaks].reverse().find((s) => s.isCurrent);
  const pill = (title: string, i: number) => <button key={title} type="button" className={`au-segpill${segment === i ? ' on' : ''}`} onClick={() => setSegment(i)}>{title}</button>;
  return {
    title: name ?? 'Streaks', toolbar: { trailing: ['questionmark.circle'] }, inset: 18,
    body: (
      <>
        <div className="au-segpills">{pill('Streaks', 0)}{pill('Times', 1)}</div>
        {segment === 0 ? (
          <div className="au-streaklist">
            <div className="au-title2">Streaks</div>
            {current && (
              <>
                <div className="au-streakrow">
                  <span className="au-subheadline au-secondary">Today · {numericDate(now)}</span>
                  <span className="au-footnote-s au-secondary">{current.text}</span>
                </div>
                <div className="au-divider" role="separator" />
              </>
            )}
            {[...streaks].reverse().map((s, i) => (
              <div key={i}>
                <div className="au-streakrow">
                  <div className="au-streakhead"><span className="au-body">{numericDate(s.start)}</span><span className="au-footnote-s au-secondary">· {formatClock(s.start)}</span>{s.isCurrent && <span className="au-streakchip">Current start date</span>}</div>
                  <div className="au-streakmeta"><span className="au-footnote-s au-secondary">{s.text}</span>{s === best && (streaks.length > 1 || s.length > 0) && <span className="au-accent-text"><Glyph name="star.fill" size={11} weight={2} /></span>}</div>
                  <div className="au-streakbar"><i style={{ width: `${Math.max(1.5, (s.length / longest) * 100)}%` }} /></div>
                </div>
                <div className="au-divider" role="separator" />
              </div>
            ))}
          </div>
        ) : (
          <div className="au-streaklist">
            <div className="au-title2">Times</div>
            {slips.days.length === 0 && <div className="au-subheadline au-secondary">When you start again, you can note how many times it happened that day. They'll show up here. Nothing here is a score.</div>}
            {slips.days.map((e, i) => (
              <div key={i}>
                <div className="au-streakrow">
                  <span className="au-body">{shortDate(e.day)}</span>
                  <div className="au-streakmeta">
                    <span className="au-dotsline">{Array.from({ length: Math.min(e.times, 6) }, (_, k) => <i key={k} />)}</span>
                    {e.times > 6 && <span className="au-caption">+{e.times - 6}</span>}
                    <span className="au-caption au-secondary" style={{ fontWeight: 600 }}>{e.times} {e.times === 1 ? 'time' : 'times'}</span>
                  </div>
                </div>
                <div className="au-divider" role="separator" />
              </div>
            ))}
            <button type="button" className="au-taptoedit" onClick={() => nav.present('prior')}>
              <div className="au-streakrow" style={{ flex: 1 }}>
                <span className="au-headline">Before tracking</span>
                <span className="au-subheadline au-secondary">On a typical day before you started tracking, how many times did it happen? Just for your own reference.</span>
                <span className="au-title3">{slips.prior} {slips.prior === 1 ? 'time' : 'times'} on a typical day</span>
              </div>
              <span className="au-tertiary"><Glyph name="chevron.right" size={16} weight={2.8} /></span>
            </button>
          </div>
        )}
      </>
    ),
  };
}

/** RecoveryPledgeView: who it is for, then "Just for today..." with a button that turns into "Pledged at ...". Nothing is saved on the website. */
export function usePledge(name?: string): DetailParts {
  const reasons = counterReasons();
  const [at, setAt] = useState<string | null>(null);
  return {
    title: "Today's pledge", toolbar: { trailing: [] }, inset: 16,
    body: (
      <>
        {reasons.people.length > 0 && <Card><div className="au-stack-8"><SectionHeader icon="heart.fill" title="Who I'm doing this for" />{reasons.people.map((p) => <div key={p} className="au-body">{p}</div>)}</div></Card>}
        {reasons.reasons.length > 0 && <Card><div className="au-stack-8"><SectionHeader icon="star.fill" title="Why it matters to me" />{reasons.reasons.map((p) => <div key={p} className="au-body">{p}</div>)}</div></Card>}
        {reasons.people.length + reasons.reasons.length === 0 && (
          <Card><div className="au-stack-8"><SectionHeader icon="heart.fill" title="Who I'm doing this for" /><div className="au-subheadline au-secondary">Add the people and reasons that matter to you, and they'll show up here each day.</div><SecondaryButton><Glyph name="plus" size={16} weight={2.4} />Add some</SecondaryButton></div></Card>
        )}
        <Card tint="sage">
          <div className="au-stack-12">
            <div className="au-title3">Just for today, I'm sticking with my choice about {name}.</div>
            {at ? <div className="au-pledged"><Glyph name="checkmark.circle.fill" size={16} />Pledged at {at}</div> : <div className="au-left"><SecondaryButton tint="sage" onClick={() => { setAt(formatClock(demoNow())); }}>I'm in for today</SecondaryButton></div>}
          </div>
        </Card>
      </>
    ),
  };
}

/** RecoveryReviewView: a Form with three optional free-text sections and Save in the corner. */
export function useReview(): DetailParts {
  const nav = useNav();
  const [vals, setVals] = useState({ helped: '', hard: '', tomorrow: '' });
  const field = (key: 'helped' | 'hard' | 'tomorrow', head: string, ph: string) => (
    <>
      <div className="au-formhead-up">{head}</div>
      <div className="au-formcard au-formcard-tight"><textarea className="au-formtext au-formtext-1" placeholder={ph} rows={1} value={vals[key]} aria-label={head} onChange={(e) => setVals((v) => ({ ...v, [key]: e.target.value }))} /></div>
    </>
  );
  return {
    title: 'Evening review', toolbar: { trailing: ['text:Save'], taps: { 'text:Save': () => nav.pop() } }, inset: 8, grouped: true,
    body: (
      <>
        <div className="au-formintro">All of this is optional, and none of it is scored. Write as much or as little as you like.</div>
        {field('helped', 'What helped today', 'Anything, even something small')}
        {field('hard', 'What was hard', "You don't have to explain it")}
        {field('tomorrow', 'One thing for tomorrow', 'Something kind to your future self')}
      </>
    ),
  };
}

