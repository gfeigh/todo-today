import { useState } from 'react';
import { findOpenSlot, isStartTimeActive, landingTime, startTimeOptions } from '../../utils/schedule.js';
import { DEFAULT_DURATION, formatDuration, formatTime, minutesNow } from '../../utils/time.js';
import './TaskInput.css';

const NEXT_HALF_HOUR = 'next-half-hour';

export default function TaskInput({ tasks, now, startTime, onAdd, onSetStartTime }) {
  const [name, setName] = useState('');
  const [error, setError] = useState('');

  // Preview where the next task will land so there are no surprises.
  const nowMinutes = minutesNow(now);
  const preview = findOpenSlot(tasks, landingTime(startTime, nowMinutes), DEFAULT_DURATION);

  function handleStartTimeChange(event) {
    const { value } = event.target;
    onSetStartTime(value === NEXT_HALF_HOUR ? null : Number(value));
  }

  function handleSubmit(event) {
    event.preventDefault();
    const trimmed = name.trim();
    if (!trimmed) {
      setError('Type a task first.');
      return;
    }
    const result = onAdd(trimmed);
    if (!result.ok) {
      setError('No open time left before midnight. Shorten or delete a task to make room.');
      return;
    }
    setName('');
    setError('');
  }

  return (
    <form className="task-input" onSubmit={handleSubmit} noValidate>
      <label htmlFor="new-task" className="visually-hidden">
        New task
      </label>
      <div className="task-input__row">
        <input
          id="new-task"
          className="task-input__field"
          type="text"
          placeholder="What are you putting off?"
          autoComplete="off"
          maxLength={80}
          value={name}
          onChange={(e) => {
            setName(e.target.value);
            if (error) setError('');
          }}
        />
        <button type="submit" className="btn btn--primary task-input__add">
          Add task
        </button>
      </div>
      <p className={`task-input__hint${error ? ' task-input__hint--error' : ''}`} aria-live="polite">
        {error ||
          (preview ? (
            <>
              Lands at{' '}
              <span className="start-time">
                <span className="start-time__chip mono" aria-hidden="true">
                  {formatTime(preview.start)}
                  <svg viewBox="0 0 10 6" width="10" height="6" fill="none">
                    <path d="M1 1l4 4 4-4" stroke="currentColor" strokeWidth="1.8" strokeLinecap="round" strokeLinejoin="round" />
                  </svg>
                </span>
                <select
                  className="start-time__select"
                  aria-label="Start time for new tasks"
                  value={preview.start}
                  onChange={handleStartTimeChange}
                >
                  {isStartTimeActive(startTime, nowMinutes) && (
                    <option value={NEXT_HALF_HOUR}>Next half hour</option>
                  )}
                  {startTimeOptions(nowMinutes).map((time) => (
                    <option key={time} value={time}>
                      {formatTime(time)}
                    </option>
                  ))}
                </select>
              </span>{' '}
              for{' '}
              {formatDuration(preview.duration)}. Drag it anywhere after.
            </>
          ) : (
            'The rest of today is booked.'
          ))}
      </p>
    </form>
  );
}
