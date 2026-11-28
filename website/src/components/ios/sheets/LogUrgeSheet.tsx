import { useState } from 'react';
import { Segmented } from '../AnchorUI';
import { demoNow, formatClock, shortDate } from '../../../content/seed';

/** The Log an urge form: when, how strong (Mild, Strong or Intense; Strong to begin with), an optional note, then Save or "Save, then ride it out". Nothing is saved on the website. */
export default function LogUrgeSheet({ scheme, onClose }: { scheme: 'light' | 'dark'; onClose: () => void }) {
  const [strength, setStrength] = useState('Strong');
  const [note, setNote] = useState('');
  const now = demoNow();
  return (
    <div className="au-sheet-wrap" data-anchor-scheme={scheme}>
      <div className="au-sheet-dim" onClick={onClose} />
      <div className="au-sheet au-sheet-form" data-anchor-scheme={scheme} role="dialog" aria-label="Log an urge">
        <div className="au-formbar au-formbar-left"><button type="button" onClick={onClose}>Cancel</button><span>Log an urge</span></div>
        <div className="au-form">
          <div className="au-formhead" style={{ paddingTop: 0 }}>When</div>
          <div className="au-formcard au-formrows"><div className="au-formrow"><span>When</span><span className="au-pillpair"><b>{shortDate(now)}</b><b>{formatClock(now)}</b></span></div></div>
          <div className="au-formhead">How strong was it?</div>
          <div className="au-formcard"><Segmented options={['Mild', 'Strong', 'Intense']} value={strength} onChange={setStrength} /></div>
          <div className="au-formnote">However it felt to you. Nothing is scored.</div>
          <div className="au-formhead">Anything you want to remember?</div>
          <div className="au-formcard"><textarea className="au-formtext" placeholder="Optional" rows={2} value={note} onChange={(e) => setNote(e.target.value)} aria-label="Note" /></div>
          <div className="au-formcard au-formrows" style={{ marginTop: 22 }}>
            <button type="button" className="au-formrow au-formaction" onClick={onClose}>Save</button>
            <button type="button" className="au-formrow au-formaction" onClick={onClose}>Save, then ride it out</button>
          </div>
        </div>
      </div>
    </div>
  );
}
