/* The Ainak — small, dependency-free behaviour.
   Everything degrades gracefully: with JS off the site is still fully readable. */
(function () {
  'use strict';

  var $ = function (sel, root) { return (root || document).querySelector(sel); };
  var $$ = function (sel, root) { return Array.prototype.slice.call((root || document).querySelectorAll(sel)); };

  /* ── sticky header shadow ─────────────────────────────────────────────── */
  var hdr = $('#hdr');
  if (hdr) {
    var onScroll = function () {
      if (window.scrollY > 8) hdr.classList.add('is-stuck');
      else hdr.classList.remove('is-stuck');
    };
    onScroll();
    window.addEventListener('scroll', onScroll, { passive: true });
  }

  /* ── mobile drawer ────────────────────────────────────────────────────── */
  var burger = $('#burger');
  var drawer = $('#drawer');
  var drawerClose = $('#drawer-close');
  function setDrawer(open) {
    if (!drawer) return;
    drawer.classList.toggle('is-open', open);
    drawer.setAttribute('aria-hidden', open ? 'false' : 'true');
    if (burger) burger.setAttribute('aria-expanded', open ? 'true' : 'false');
    document.body.style.overflow = open ? 'hidden' : '';
  }
  if (burger) burger.addEventListener('click', function () { setDrawer(true); });
  if (drawerClose) drawerClose.addEventListener('click', function () { setDrawer(false); });
  if (drawer) $$('a', drawer).forEach(function (a) { a.addEventListener('click', function () { setDrawer(false); }); });
  document.addEventListener('keydown', function (e) { if (e.key === 'Escape') setDrawer(false); });

  /* ── reveal on scroll ─────────────────────────────────────────────────── */
  var revealables = $$('.rv');
  if (revealables.length) {
    if (!('IntersectionObserver' in window)) {
      revealables.forEach(function (el) { el.classList.add('is-in'); });
    } else {
      var io = new IntersectionObserver(function (entries) {
        entries.forEach(function (entry) {
          if (entry.isIntersecting) {
            entry.target.classList.add('is-in');
            io.unobserve(entry.target);
          }
        });
      }, { rootMargin: '0px 0px -8% 0px', threshold: 0.08 });
      revealables.forEach(function (el) { io.observe(el); });
    }
  }

  /* ── frame filters ────────────────────────────────────────────────────── */
  var frameGrid = $('#frames');
  if (frameGrid) {
    $$('.chip').forEach(function (chip) {
      chip.addEventListener('click', function () {
        $$('.chip').forEach(function (c) { c.classList.remove('is-active'); });
        chip.classList.add('is-active');
        var key = (chip.dataset.filter || 'all').toLowerCase();
        $$('.frame', frameGrid).forEach(function (card) {
          var tags = (card.dataset.tags || '').toLowerCase();
          var show = key === 'all' || tags.indexOf(key) !== -1;
          card.style.display = show ? '' : 'none';
        });
        var count = $$('.frame', frameGrid).filter(function (c) { return c.style.display !== 'none'; }).length;
        var out = $('#frame-count');
        if (out) out.textContent = count + ' frames';
      });
    });
  }

  /* ── accordion (FAQ, journal) ─────────────────────────────────────────── */
  $$('.acc__head').forEach(function (btn) {
    btn.addEventListener('click', function () {
      var item = btn.closest('.acc');
      if (!item) return;
      var open = item.classList.toggle('is-open');
      btn.setAttribute('aria-expanded', open ? 'true' : 'false');
      var body = $('.acc__body', item);
      if (body) body.style.maxHeight = open ? body.scrollHeight + 'px' : '0px';
    });
  });

  /* ── booking form → WhatsApp (no backend needed) ──────────────────────── */
  var form = $('#booking');
  if (form) {
    form.addEventListener('submit', function (e) {
      e.preventDefault();
      var data = new FormData(form);
      var name = (data.get('name') || '').toString().trim();
      var phone = (data.get('phone') || '').toString().trim();
      var branch = (data.get('branch') || '').toString();
      var when = (data.get('when') || '').toString();
      var topic = (data.get('topic') || 'eye test').toString();
      var msg = (data.get('message') || '').toString().trim();
      if (!name || !phone) {
        var note = $('#form-note');
        if (note) { note.textContent = 'Please add your name and phone number.'; note.style.color = '#b4451f'; }
        return;
      }
      var number = form.dataset.whatsapp || '';
      var text = 'Hello The Ainak,%0A%0A'
        + '*Name:* ' + encodeURIComponent(name) + '%0A'
        + '*Phone:* ' + encodeURIComponent(phone) + '%0A'
        + '*Topic:* ' + encodeURIComponent(topic) + '%0A'
        + '*Branch:* ' + encodeURIComponent(branch) + '%0A'
        + '*Preferred time:* ' + encodeURIComponent(when || 'any') + '%0A'
        + (msg ? '%0A' + encodeURIComponent(msg) : '');
      var url = 'https://wa.me/' + number + '?text=' + text;
      window.open(url, '_blank', 'noopener');
      var note2 = $('#form-note');
      if (note2) {
        note2.textContent = 'Opening WhatsApp with your message — press send there. We reply within shop hours.';
        note2.style.color = '';
      }
    });
  }

  /* ── year ─────────────────────────────────────────────────────────────── */
  var yr = $('#yr');
  if (yr) yr.textContent = String(new Date().getFullYear());

  /* ── current page highlight (if a page forgot aria-current) ───────────── */
  var path = location.pathname.split('/').pop() || 'index.html';
  $$('.nav a').forEach(function (a) {
    if (a.getAttribute('href') === path && !a.hasAttribute('aria-current')) {
      a.setAttribute('aria-current', 'page');
    }
  });
})();
