import { useState } from 'react';
import { Card, MascotFace, MascotPresence, PrimaryButton, RangeSlider, SecondaryButton, SectionHeader, type MascotTone } from '../AnchorUI';
import { checkInQuestions } from '../../../content/seed';

/**
 * CheckInSliderView: the check-in sheet. Five sliders (more is better on all of them), a button for the optional questions, and Finish.
 * The questions stage shows one question at a time with a mascot, a progress bar, a text box and starter chips. Nothing is saved on the website.
 * The mascot's mood follows the prompt: gentle is sage, quiet day is the accent at about 70%, the others are the accent.
 */
const SLIDERS = [
  { title: 'Physical energy', icon: 'bolt.fill', low: 'running on empty', high: 'fully charged' },
  { title: 'Mental clarity', icon: 'lightbulb.fill', low: 'foggy', high: 'clear' },
  { title: 'Room in your head', icon: 'cloud.fill', low: 'crowded', high: 'plenty of space' },
  { title: 'Physical energy to move', icon: 'figure.walk', low: 'hard to move', high: 'ready to move' },
  { title: 'Social energy', icon: 'person.2.fill', low: 'need space', high: 'up for company' },
];
const toneOf = (mood: string): MascotTone => (mood === 'gentle' ? 'sage' : mood === 'quietDay' ? 'soft' : 'accent');

export default function CheckInSheet({ scheme, onClose, arg }: { scheme: 'light' | 'dark'; onClose: () => void; arg?: string }) {
  const questions = checkInQuestions();
  const [values, setValues] = useState<number[]>(SLIDERS.map(() => 0.5));
  const [collapsed, setCollapsed] = useState(false);
  const [step, setStep] = useState<number | null>(arg === 'questions' ? 0 : null);
  const [answers, setAnswers] = useState<string[]>(questions.map(() => ''));
  const q = step === null ? null : questions[step];
  return (
    <div className="au-sheet-wrap" data-anchor-scheme={scheme}>
      <div className="au-sheet-dim" />
      <div className="au-sheet" data-anchor-scheme={scheme} role="dialog" aria-label="Check in">
        <div className="au-sheet-top" data-on={collapsed ? '' : undefined}>
          <button type="button" className="au-skip" onClick={onClose}>Skip</button>
          <span className="au-sheet-inline">Check in</span>
        </div>
        {q && step !== null ? (
          <>
            <div className="au-sheet-scroll" onScroll={(e) => setCollapsed(e.currentTarget.scrollTop > 50)}>
              <h1 className="au-sheet-title">Check in</h1>
              <MascotFace tone={toneOf(q.mood)} />
              <div className="au-qbar"><i style={{ width: `${((step + 1) / questions.length) * 100}%` }} /></div>
              <div className="au-caption au-secondary au-center" style={{ paddingTop: 12 }}>Question {step + 1} of {questions.length}, skip any of these</div>
              <div className="au-q-text">{q.text}</div>
              <div className="au-q-detail">{q.detail}</div>
              <textarea className="au-q-box" placeholder="Optional" value={answers[step]} aria-label={q.text} onChange={(e) => setAnswers((a) => a.map((x, i) => (i === step ? e.target.value : x)))} />
              {q.starters.length > 0 && (
                <>
                  <div className="au-caption au-secondary" style={{ padding: '12px 0 6px' }}>Need a start?</div>
                  <div className="au-q-chips">{q.starters.map((s) => <button key={s} type="button" onClick={() => setAnswers((a) => a.map((x, i) => (i === step ? s : x)))}>{s}</button>)}</div>
                </>
              )}
            </div>
            <div className="au-sheet-bar">
              <div className="au-btn-row">
                {step > 0 && <SecondaryButton onClick={() => setStep(step - 1)}>Back</SecondaryButton>}
                <PrimaryButton onClick={() => (step === questions.length - 1 ? onClose() : setStep(step + 1))}>{step === questions.length - 1 ? 'Finish' : 'Next'}</PrimaryButton>
              </div>
              <button type="button" className="au-linkplain" onClick={onClose}>Finish now, skip the rest</button>
            </div>
          </>
        ) : (
          <>
            <div className="au-sheet-scroll" onScroll={(e) => setCollapsed(e.currentTarget.scrollTop > 50)}>
              <h1 className="au-sheet-title">Check in</h1>
              <div className="au-sheet-stack">
                <MascotPresence line="Want to check in? Totally fine to skip." tone="sage" />
                {SLIDERS.map((sl, i) => (
                  <Card key={sl.title}>
                    <div className="au-stack-8">
                      <SectionHeader icon={sl.icon} title={sl.title} />
                      <RangeSlider label={sl.title} value={values[i]} onChange={(v) => setValues((all) => all.map((x, j) => (j === i ? v : x)))} />
                      <div className="au-slider-ends"><span>{sl.low}</span><span>{sl.high}</span></div>
                    </div>
                  </Card>
                ))}
                <div className="au-footnote">More = better, across all five. Just for you, nothing here is scored, averaged, or shown as a streak.</div>
              </div>
            </div>
            <div className="au-sheet-bar">
              <SecondaryButton onClick={() => setStep(0)}>A few optional questions</SecondaryButton>
              <PrimaryButton onClick={onClose}>Finish</PrimaryButton>
              <div className="au-caption au-secondary">Finishing here is complete. The questions are extra, not required.</div>
            </div>
          </>
        )}
      </div>
    </div>
  );
}
