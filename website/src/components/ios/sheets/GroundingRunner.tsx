import { useState } from 'react';
import { StatusBar } from '../AnchorUI';
import { groundingToolDetail } from '../../../content/seed';

/**
 * The guided grounding tool: a full-screen cover that shows one step at a time. Close (top left), the tool's name, a thin progress bar,
 * "Step n of N", the step in the middle, and Back / Next / Done in sage at the bottom. The steps are the tool's lines, one per line.
 */
export default function GroundingRunner({ scheme, onClose, arg }: { scheme: 'light' | 'dark'; onClose: () => void; arg?: string }) {
  const tool = groundingToolDetail(arg ?? '');
  const steps = (tool?.steps ?? '').split('\n').map((s) => s.trim()).filter(Boolean);
  const [i, setI] = useState(0);
  const last = i >= steps.length - 1;
  return (
    <div className="au-sheet au-cover" data-anchor-scheme={scheme} role="dialog" aria-label={tool?.title ?? 'Grounding tool'}>
      <StatusBar />
      <div className="au-run-top"><button type="button" className="au-skip" onClick={onClose}>Close</button><span className="au-run-title">{tool?.title}</span></div>
      <div className="au-run-bar"><i style={{ width: `${((i + 1) / Math.max(steps.length, 1)) * 100}%` }} /></div>
      <div className="au-caption au-secondary au-center" style={{ paddingTop: 12 }}>Step {i + 1} of {steps.length}</div>
      <div className="au-run-step">{steps[i]}</div>
      <div className="au-run-actions">
        {i > 0 && <button type="button" className="au-run-back" onClick={() => setI(i - 1)}>Back</button>}
        <button type="button" className="au-run-next" onClick={() => (last ? onClose() : setI(i + 1))}>{last ? 'Done' : 'Next'}</button>
      </div>
    </div>
  );
}
