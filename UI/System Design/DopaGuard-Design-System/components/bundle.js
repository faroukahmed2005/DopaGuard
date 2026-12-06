/* @ds-bundle: {"format":4,"namespace":"DopaGuard","components":[{"name":"Button"},{"name":"Card"},{"name":"PriorityChip"},{"name":"AppChip"},{"name":"ScoreBadge"},{"name":"Switch"},{"name":"ProgressBar"},{"name":"FocusScoreCard"},{"name":"BottomNav"},{"name":"BottomSheet"},{"name":"Dialog"},{"name":"Notification"},{"name":"Skeleton"},{"name":"Spinner"},{"name":"EmptyState"},{"name":"AppIcon"},{"name":"SplashScreen"},{"name":"Icon"},{"name":"LockScreen"},{"name":"SurveySheet"},{"name":"PermissionCard"},{"name":"TaskRow"},{"name":"StatusBanner"}]} */
(function () {
  var React = window.React;
  var h = React.createElement;
  function cx() { return Array.prototype.filter.call(arguments, Boolean).join(' '); }

  /* Level from the ROUNDED Focus Score (file 04 §2): Healthy 61-100, Moderate 31-60, At risk 0-30. */
  var HEALTHY_FOCUS = 61;
  function levelOf(score) { var s = Math.round(score); return s >= 61 ? 'healthy' : s >= 31 ? 'moderate' : 'risk'; }
  var LEVEL_LABEL = { healthy: 'Healthy', moderate: 'Moderate', risk: 'At risk' };
  var LEVEL_ICON = { healthy: 'leaf', moderate: 'wave-sine', risk: 'warning-circle' };

  function Icon(p) {
    var weight = p.weight === 'fill' ? 'ph-fill' : p.weight === 'bold' ? 'ph-bold' : 'ph';
    return h('i', { className: cx('dg-icon', weight, 'ph-' + p.name, p.className), style: { fontSize: (p.size || 24) + 'px', color: p.color }, 'aria-hidden': p.label ? undefined : true, 'aria-label': p.label, role: p.label ? 'img' : undefined });
  }

  function Spinner(p) {
    return h('span', { className: 'dg-spinner', role: 'progressbar', 'aria-label': p.label || 'Loading', style: p.size ? { width: p.size, height: p.size } : undefined });
  }

  function Button(p) {
    var variant = p.variant || 'primary';
    return h('button', {
      type: p.type || 'button', className: cx('dg-btn', 'dg-btn-' + variant, p.size === 'sm' && 'dg-btn-sm', p.fullWidth && 'dg-btn-full', p.className),
      disabled: p.disabled || p.loading, onClick: p.onClick, 'aria-busy': p.loading || undefined
    },
      p.loading ? h(Spinner, { label: 'Loading' }) : p.icon ? h(Icon, { name: p.icon, size: 20 }) : null,
      p.children,
      p.iconRight && !p.loading ? h(Icon, { name: p.iconRight, size: 20 }) : null);
  }

  function Card(p) {
    var tap = !!p.onClick;
    return h('div', {
      className: cx('dg-card', p.variant === 'outlined' && 'dg-card-outlined', p.variant === 'raised' && 'dg-card-raised', tap && 'dg-card-tap', p.className),
      onClick: p.onClick, role: tap ? 'button' : undefined, tabIndex: tap ? 0 : undefined, style: p.style
    },
      (p.title || p.trailing) ? h('div', { className: 'dg-card-head' }, h('h3', { className: 'dg-title' }, p.title), p.trailing) : null,
      p.children);
  }

  function PriorityChip(p) {
    var level = p.level || 'medium';
    var label = { high: 'High', medium: 'Medium', low: 'Low' }[level];
    return h('span', { className: 'dg-chip' }, h('span', { className: cx('dg-chip-dot', level) }), p.children || label);
  }

  function AppChip(p) {
    return h('button', { type: 'button', className: cx('dg-appchip', p.selected && 'selected'), onClick: p.onClick, 'aria-pressed': p.selected ? true : undefined },
      h('span', { className: 'dg-appchip-avatar', style: { background: p.color || 'var(--palette-slate-gray)' } }, p.initial || (p.name || '?').charAt(0)),
      h('span', null, p.name),
      p.usage ? h('span', { className: 'dg-appchip-meta' }, p.usage) : null,
      p.locked ? h(Icon, { name: 'lock-simple', size: 16, label: 'Locked' }) : null);
  }

  function ScoreBadge(p) {
    var level = p.level || levelOf(p.score || 0);
    return h('span', { className: cx('dg-badge', 'dg-badge-' + level) }, h(Icon, { name: LEVEL_ICON[level], weight: 'fill', size: 14 }), p.children || LEVEL_LABEL[level]);
  }

  function Switch(p) {
    var sw = h('button', { type: 'button', role: 'switch', className: 'dg-switch', 'aria-checked': !!p.checked, 'aria-label': p.label ? undefined : p.ariaLabel, disabled: p.disabled, onClick: function () { if (p.onChange) p.onChange(!p.checked); } });
    if (!p.label) return sw;
    return h('label', { className: 'dg-switch-row' },
      h('span', { className: 'dg-switch-text' }, h('span', { className: 'dg-title', style: { fontSize: '15px', display: 'block' } }, p.label), p.description ? h('span', { className: 'dg-body' }, p.description) : null),
      sw);
  }

  function ProgressBar(p) {
    var max = p.max || 100, pct = Math.max(0, Math.min(100, (p.value / max) * 100));
    return h('div', { className: cx('dg-progress', p.size === 'sm' && 'dg-progress-sm') },
      (p.label || p.valueLabel) ? h('div', { className: 'dg-progress-head' }, h('span', null, p.label), h('span', null, p.valueLabel)) : null,
      h('div', { className: 'dg-progress-track', role: 'progressbar', 'aria-valuemin': 0, 'aria-valuemax': max, 'aria-valuenow': p.value, 'aria-label': p.label },
        h('div', { className: cx('dg-progress-fill', p.tone && p.tone !== 'primary' && p.tone), style: { width: pct + '%' } })));
  }

  function ScoreRing(p) {
    var r = 54, c = 2 * Math.PI * r, off = c * (1 - Math.max(0, Math.min(100, p.score)) / 100);
    return h('div', { className: 'dg-score-ring', role: 'img', 'aria-label': 'Focus Score ' + p.score + ' out of 100, ' + LEVEL_LABEL[p.level] },
      h('svg', { viewBox: '0 0 132 132' },
        h('circle', { className: 'track', cx: 66, cy: 66, r: r, fill: 'none', strokeWidth: 12 }),
        h('circle', { className: cx('arc', p.level), cx: 66, cy: 66, r: r, fill: 'none', strokeWidth: 12, strokeLinecap: 'round', strokeDasharray: c, strokeDashoffset: off })),
      h('div', { className: 'dg-score-num' }, h('b', null, p.score), h('small', null, '/ 100')));
  }

  function FocusScoreCard(p) {
    var score = Math.round(p.score), level = p.level || levelOf(score);
    var toHealthy = Math.max(0, HEALTHY_FOCUS - score);
    var stats = p.stats || [];
    var history = [];
    if (p.yesterday != null) history.push('Yesterday: ' + p.yesterday);
    if (p.avg3 != null) history.push('3-day average: ' + p.avg3);
    return h(Card, { className: 'dg-score', onClick: p.onClick },
      h('div', { className: 'dg-score-top' },
        h(ScoreRing, { score: score, level: level }),
        h('div', { className: 'dg-score-copy' },
          h('span', { className: 'dg-overline' }, 'Focus Score'),
          h(ScoreBadge, { level: level }),
          h('p', { className: 'dg-score-headline' }, toHealthy > 0 ? toHealthy + ' points to the healthy zone' : 'You\u2019re in the healthy zone \u2713'),
          history.length ? h('span', { className: 'dg-caption' }, history.join(' \u00b7 ')) : null)),
      stats.length ? h('div', { className: 'dg-score-stats' }, stats.map(function (s, i) {
        return h('div', { key: i, className: 'dg-score-stat' }, h('b', null, s.value), h('span', { className: 'dg-caption' }, s.label));
      })) : null,
      p.estimatedBy ? h('div', { className: 'dg-score-source' }, h(Icon, { name: 'info', size: 14 }), 'Estimated by: ' + p.estimatedBy) : null);
  }

  var NAV_ITEMS = [
    { id: 'home', label: 'Home', icon: 'house' },
    { id: 'tasks', label: 'Tasks', icon: 'check-square' },
    { id: 'challenges', label: 'Challenges', icon: 'trophy' },
    { id: 'settings', label: 'Settings', icon: 'gear-six' }
  ];
  function BottomNav(p) {
    var items = p.items || NAV_ITEMS, active = p.active || items[0].id;
    return h('nav', { className: 'dg-nav', 'aria-label': 'Main' }, items.map(function (it) {
      var on = it.id === active;
      return h('button', { key: it.id, type: 'button', className: cx('dg-nav-item', on && 'active'), 'aria-current': on ? 'page' : undefined, onClick: function () { if (p.onChange) p.onChange(it.id); } },
        h('span', { className: 'dg-nav-pill' }, h(Icon, { name: it.icon, weight: on ? 'fill' : 'regular', size: 24 })),
        it.label);
    }));
  }

  function BottomSheet(p) {
    if (p.open === false) return null;
    return h('div', { className: cx('dg-overlay', 'sheet', p.inline && 'inline'), onClick: function (e) { if (e.target === e.currentTarget && p.onClose) p.onClose(); } },
      h('div', { className: 'dg-sheet', role: 'dialog', 'aria-modal': true, 'aria-label': p.title },
        h('div', { className: 'dg-sheet-handle' }),
        p.title ? h('h2', { className: 'dg-sheet-title' }, p.title) : null,
        p.description ? h('p', { className: 'dg-sheet-body' }, p.description) : null,
        p.children,
        p.actions ? h('div', { className: 'dg-sheet-actions' }, p.actions) : null));
  }

  function Dialog(p) {
    if (p.open === false) return null;
    return h('div', { className: cx('dg-overlay', 'dialog', p.inline && 'inline') },
      h('div', { className: 'dg-dialog', role: 'alertdialog', 'aria-modal': true, 'aria-label': p.title },
        p.icon ? h('div', { className: cx('dg-dialog-icon', p.tone === 'risk' && 'risk') }, h(Icon, { name: p.icon, size: 28 })) : null,
        h('h2', { className: 'dg-dialog-title' }, p.title),
        p.body ? h('p', { className: 'dg-dialog-body' }, p.body) : null,
        h('div', { className: 'dg-dialog-actions' }, p.actions)));
  }

  function Notification(p) {
    if (p.variant === 'banner') {
      return h('div', { className: 'dg-banner', role: 'status' }, h(Icon, { name: p.icon || 'sparkle', size: 20 }), h('span', null, p.body || p.title),
        p.actionLabel ? h('button', { type: 'button', onClick: p.onAction }, p.actionLabel) : null);
    }
    return h('div', { className: 'dg-notif', role: 'status' },
      h('div', { className: 'dg-notif-icon' }, h(AppIcon, { size: 22, bare: true })),
      h('div', { className: 'dg-notif-main' },
        h('div', { className: 'dg-notif-meta' }, 'DopaGuard · ' + (p.time || 'now')),
        h('p', { className: 'dg-notif-title' }, p.title),
        p.body ? h('p', { className: 'dg-notif-body' }, p.body) : null,
        p.actions ? h('div', { className: 'dg-notif-actions' }, p.actions.map(function (a, i) { return h('button', { key: i, type: 'button', onClick: a.onClick }, a.label); })) : null));
  }

  function Skeleton(p) {
    if (p.lines) {
      var rows = [];
      for (var i = 0; i < p.lines; i++) rows.push(h('div', { key: i, className: 'dg-skeleton', style: { height: 12, width: i === p.lines - 1 ? '60%' : '100%' } }));
      return h('div', { style: { display: 'flex', flexDirection: 'column', gap: 8 }, 'aria-hidden': true }, rows);
    }
    return h('div', { className: 'dg-skeleton', 'aria-hidden': true, style: { width: p.width || '100%', height: p.height || 16, borderRadius: p.circle ? 'var(--radius-full)' : p.radius } });
  }

  function EmptyState(p) {
    return h('div', { className: 'dg-empty' },
      h('div', { className: 'dg-empty-art' }, h(Icon, { name: p.icon || 'leaf', size: 48 })),
      h('h3', { className: 'dg-empty-title' }, p.title),
      p.body ? h('p', { className: 'dg-empty-body' }, p.body) : null,
      p.action || null);
  }

  /* The D-ring mark: a vertical stem plus the right half of a ring (the D), with the left half as a faint track that completes the focus ring. */
  function Mark(p) {
    return h('svg', { viewBox: '0 0 108 108', width: p.size, height: p.size, 'aria-hidden': true, style: { display: 'block' } },
      h('path', { className: 'dg-mark-track', d: 'M54 26 A28 28 0 0 0 54 82', fill: 'none', strokeWidth: 9, strokeLinecap: 'round' }),
      h('path', { className: 'dg-mark-stroke', d: 'M54 26 V82 M54 26 A28 28 0 0 1 54 82', fill: 'none', strokeWidth: 9, strokeLinecap: 'round', strokeLinejoin: 'round' }));
  }

  function AppIcon(p) {
    var size = p.size || 64;
    if (p.bare) return h('span', { className: 'dg-appicon' }, h(Mark, { size: size }));
    var round = p.shape === 'circle' ? 54 : 24;
    return h('span', { className: 'dg-appicon', role: 'img', 'aria-label': 'DopaGuard', style: { display: 'inline-block', width: size, height: size } },
      h('svg', { viewBox: '0 0 108 108', width: size, height: size, style: { display: 'block' } },
        h('rect', { className: 'dg-appicon-bg', width: 108, height: 108, rx: round }),
        h('path', { className: 'dg-mark-track', d: 'M54 26 A28 28 0 0 0 54 82', fill: 'none', strokeWidth: 9, strokeLinecap: 'round' }),
        h('path', { className: 'dg-mark-stroke', d: 'M54 26 V82 M54 26 A28 28 0 0 1 54 82', fill: 'none', strokeWidth: 9, strokeLinecap: 'round', strokeLinejoin: 'round' })));
  }

  function Logo(p) {
    return h('span', { className: 'dg-logo' }, h(Mark, { size: p.size || 40 }), h('span', { className: 'dg-logo-name' }, 'DopaGuard'));
  }

  function SplashScreen(p) {
    return h('div', { className: 'dg-splash' },
      h(Mark, { size: p.markSize || 96 }),
      h('p', { className: 'dg-splash-name' }, 'DopaGuard'),
      p.loading ? h(Spinner, { label: 'Loading' }) : null,
      h('span', { className: 'dg-splash-tag' }, p.tagline || 'Less scrolling. More you.'));
  }


  /* Full-screen lock overlay (file 04 §8-9). variant: morning | limit. phase: idle | countdown | unlocked. */
  function LockScreen(p) {
    var morning = p.variant !== 'limit';
    var app = p.appName || 'TikTok';
    var left = p.bypassLeft == null ? 3 : p.bypassLeft;
    var title = morning ? 'Good morning \u2600\ufe0f' : 'That\u2019s today\u2019s time';
    var body = morning ? 'Plan your day first \u2014 add 3 tasks to unlock ' + app + '.' : 'You\u2019ve reached today\u2019s limit (' + (p.limit || 90) + ' min).';
    var countdown = p.phase === 'countdown';
    return h('div', { className: 'dg-lock', role: 'dialog', 'aria-label': 'App locked' },
      p.focusMode ? h('span', { className: 'dg-tag' }, h(Icon, { name: 'lock-simple', weight: 'fill', size: 14 }), 'Focus Mode') : h('span'),
      h('div', { className: 'dg-lock-main' },
        countdown
          ? h('div', { className: 'dg-lock-count', role: 'timer', 'aria-label': (p.seconds || 30) + ' seconds' }, h('b', null, p.seconds == null ? 30 : p.seconds), h('small', null, 'seconds'))
          : h('div', { className: 'dg-lock-art' }, h(Icon, { name: morning ? 'sun-horizon' : 'hourglass-medium', size: 40 })),
        h('h2', { className: 'dg-lock-title' }, countdown ? 'Unlocking for 10 minutes' : title),
        h('p', { className: 'dg-lock-body' }, countdown ? 'Take a breath. You can still change your mind.' : body),
        !morning && !countdown && p.children ? p.children : null),
      h('div', { className: 'dg-lock-actions' },
        countdown
          ? h(Button, { variant: 'secondary', fullWidth: true, onClick: p.onCancel }, 'Cancel')
          : h(Button, { variant: 'primary', fullWidth: true, icon: morning ? 'plus' : 'trophy', onClick: p.onPrimary }, morning ? 'Add tasks' : 'See challenge'),
        !countdown ? (left > 0
          ? h(Button, { variant: 'text', onClick: p.onBypass }, 'I need it now (' + left + ' left)')
          : h('span', { className: 'dg-caption' }, 'No more unlocks today')) : null));
  }

  var SURVEY_OPTIONS = [{ id: 'useful', label: 'Useful', emoji: '\ud83d\ude0a' }, { id: 'mixed', label: 'Mixed', emoji: '\ud83d\ude10' }, { id: 'wasted', label: 'Wasted', emoji: '\ud83d\ude1e' }];
  function SurveyRow(p) {
    return h('div', { className: 'dg-survey-row', role: 'radiogroup', 'aria-label': p.app },
      h('div', { className: 'dg-survey-head' }, h('span', { className: 'dg-title', style: { fontSize: '15px' } }, p.app), h('span', { className: 'dg-caption' }, p.time)),
      h('div', { className: 'dg-seg' }, SURVEY_OPTIONS.map(function (o) {
        var on = p.value === o.id;
        return h('button', { key: o.id, type: 'button', role: 'radio', 'aria-checked': on, className: cx('dg-seg-btn', on && 'on'), onClick: function () { if (p.onChange) p.onChange(o.id); } }, h('span', { 'aria-hidden': true }, o.emoji), o.label);
      })));
  }
  /* Daily survey content (file 05 #11): top 2 apps + optional "Is DopaGuard helping?". Every row optional; Skip always visible. */
  function SurveySheet(p) {
    var rows = p.apps || [];
    return h('div', { className: 'dg-survey' },
      rows.map(function (a, i) { return h(SurveyRow, { key: i, app: a.app, time: a.time, value: a.value, onChange: function (v) { if (p.onAnswer) p.onAnswer(i, v); } }); }),
      p.askHelping ? h('div', { className: 'dg-survey-row' },
        h('span', { className: 'dg-title', style: { fontSize: '15px' } }, 'Is DopaGuard helping?'),
        h('div', { className: 'dg-seg' }, ['Yes', 'A little', 'Not really'].map(function (l) {
          return h('button', { key: l, type: 'button', className: cx('dg-seg-btn', p.helping === l && 'on'), 'aria-pressed': p.helping === l, onClick: function () { if (p.onHelping) p.onHelping(l); } }, l);
        }))) : null);
  }

  function PermissionCard(p) {
    return h('div', { className: cx('dg-perm', p.granted && 'granted') },
      h('div', { className: 'dg-perm-icon' }, h(Icon, { name: p.icon || 'shield-check', size: 24 })),
      h('div', { className: 'dg-perm-main' }, h('p', { className: 'dg-title', style: { fontSize: '15px' } }, p.title), h('p', { className: 'dg-body' }, p.description)),
      p.granted
        ? h('span', { className: 'dg-perm-ok' }, h(Icon, { name: 'check-circle', weight: 'fill', size: 20 }), 'Granted')
        : h(Button, { variant: 'secondary', size: 'sm', onClick: p.onGrant }, 'Grant'));
  }

  function TaskRow(p) {
    var meta = [p.time, p.duration].filter(Boolean).join(' \u00b7 ');
    return h('div', { className: cx('dg-task', p.done && 'done') },
      h('button', { type: 'button', role: 'checkbox', 'aria-checked': !!p.done, 'aria-label': 'Mark ' + p.title + ' done', className: 'dg-task-check', onClick: function () { if (p.onToggle) p.onToggle(!p.done); } },
        p.done ? h(Icon, { name: 'check', weight: 'bold', size: 16 }) : null),
      h('div', { className: 'dg-task-main' }, h('p', { className: 'dg-task-title' }, p.title), meta ? h('span', { className: 'dg-caption' }, meta) : null),
      p.priority ? h(PriorityChip, { level: p.priority }) : null);
  }

  /* Inline status strip: baseline progress, Focus Mode on/ending, Gaming Mode starting. */
  function StatusBanner(p) {
    var v = p.variant || 'baseline';
    if (v === 'baseline') {
      var day = p.day || 1, dots = [];
      for (var i = 1; i <= 3; i++) dots.push(h('span', { key: i, className: cx('dg-dot', i <= day && 'on') }));
      return h('div', { className: 'dg-status' }, h(Icon, { name: 'binoculars', size: 20 }),
        h('span', { className: 'dg-status-text' }, p.text || 'Learning your habits \u2014 day ' + day + ' of 3'), h('span', { className: 'dg-dots', 'aria-hidden': true }, dots));
    }
    if (v === 'focus') return h('span', { className: 'dg-tag' }, h(Icon, { name: 'lock-simple', weight: 'fill', size: 14 }), p.text || 'Focus Mode');
    return h('div', { className: 'dg-status' }, h(Icon, { name: p.icon || 'clock-countdown', size: 20 }), h('span', { className: 'dg-status-text' }, p.text));
  }

  window.DopaGuard = window.DopaGuard || {};
  Object.assign(window.DopaGuard, {
    Icon: Icon, Button: Button, Card: Card, PriorityChip: PriorityChip, AppChip: AppChip, ScoreBadge: ScoreBadge, Switch: Switch,
    ProgressBar: ProgressBar, FocusScoreCard: FocusScoreCard, BottomNav: BottomNav, BottomSheet: BottomSheet, Dialog: Dialog,
    Notification: Notification, Skeleton: Skeleton, Spinner: Spinner, EmptyState: EmptyState, AppIcon: AppIcon, Logo: Logo, Mark: Mark,
    SplashScreen: SplashScreen, LockScreen: LockScreen, SurveySheet: SurveySheet, SurveyRow: SurveyRow, PermissionCard: PermissionCard, TaskRow: TaskRow, StatusBanner: StatusBanner, levelOf: levelOf, HEALTHY_FOCUS: HEALTHY_FOCUS
  });
})();
