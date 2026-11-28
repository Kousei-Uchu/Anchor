import { useState } from 'react';

/** The "Before tracking" editor: a medium sheet with one stepper (0 to 50) and a note. Changes are not saved on the website. */
export default function PriorTimesSheet({ scheme, onClose, arg }: { scheme: 'light' | 'dark'; onClose: () => void; arg?: string }) {
  const [n, setN] = useState(Number(arg ?? 2) || 2);
  return (
    <div className="au-sheet-wrap" data-anchor-scheme={scheme}>
      <div className="au-sheet-dim" onClick={onClose} />
      <div className="au-sheet au-sheet-form au-sheet-medium" data-anchor-scheme={scheme} role="dialog" aria-label="Before tracking">
        <div className="au-formbar"><span>Before tracking</span><button type="button" onClick={onClose}>Done</button></div>
        <div className="au-form">
          <div className="au-formcard au-formrows">
            <div className="au-formrow"><span>{n} {n === 1 ? 'time' : 'times'}</span>
              <span className="au-stepper"><button type="button" aria-label="Fewer" onClick={() => setN((v) => Math.max(0, v - 1))}>−</button><button type="button" aria-label="More" onClick={() => setN((v) => Math.min(50, v + 1))}>+</button></span>
            </div>
          </div>
          <div className="au-formnote">On a typical day before you started tracking, how many times did it happen? Just for your own reference.</div>
        </div>
      </div>
    </div>
  );
}
