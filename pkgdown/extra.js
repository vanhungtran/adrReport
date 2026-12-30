// Exact Sequential Slimbox v2.05 Curtain Lightbox (Height -> Width -> Image Fade -> Caption Slide)
(function() {
  'use strict';

  function initSlimbox() {
    if (document.getElementById('lbOverlay')) return;
    const markup = `
      <div id="lbOverlay"></div>
      <div id="lbCenter">
        <div id="lbImageWrap">
          <img id="lbImage" alt="" />
          <a id="lbPrevLink" href="#" title="Previous (Left arrow)"><span>&lsaquo; Prev</span></a>
          <a id="lbNextLink" href="#" title="Next (Right arrow)"><span>Next &rsaquo;</span></a>
        </div>
      </div>
      <div id="lbBottomContainer">
        <div id="lbBottom">
          <a id="lbCloseLink" href="#" title="Close (Esc)">Close &times;</a>
          <div id="lbCaption"></div>
          <div id="lbSaveWrap"><a id="lbSaveLink" href="#" target="_blank" rel="noopener">link to image</a> (right-click to save)</div>
          <div id="lbNumber"></div>
          <div style="clear: both;"></div>
        </div>
      </div>
    `;
    document.body.insertAdjacentHTML('beforeend', markup);

    const overlay   = document.getElementById('lbOverlay');
    const center    = document.getElementById('lbCenter');
    const imageWrap = document.getElementById('lbImageWrap');
    const lbImg     = document.getElementById('lbImage');
    const prevLink  = document.getElementById('lbPrevLink');
    const nextLink  = document.getElementById('lbNextLink');
    const bottomBox = document.getElementById('lbBottomContainer');
    const bottomEl  = document.getElementById('lbBottom');
    const closeLink = document.getElementById('lbCloseLink');
    const captionEl = document.getElementById('lbCaption');
    const saveLink  = document.getElementById('lbSaveLink');
    const numberEl  = document.getElementById('lbNumber');

    const RESIZE_MS = 400;
    const FADE_MS   = 400;
    const SWING     = 'cubic-bezier(0.45, 0.05, 0.55, 0.95)';

    let gallery = [];
    let activeIdx = -1;
    let isOpen = false;
    let curW = 400;
    let curH = 400;
    let timers = [];

    function clearTimers() {
      timers.forEach(t => clearTimeout(t));
      timers = [];
    }

    function getZoomableImages() {
      const imgs = Array.from(document.querySelectorAll('main img, .content img, article img'));
      return imgs.filter(img => {
        if (img.classList.contains('no-zoom')) return false;
        if (img.closest('#lbCenter, #lbBottomContainer, .sidebar, nav, header, footer')) return false;
        if (img.naturalWidth > 0 && img.naturalWidth < 60 && img.naturalHeight < 60) return false;
        return true;
      });
    }

    function getCaption(img) {
      const fig = img.closest('figure');
      if (fig) {
        const fc = fig.querySelector('figcaption');
        if (fc && fc.textContent.trim()) return fc.textContent.trim();
      }
      return img.getAttribute('alt') || img.getAttribute('title') || '';
    }

    function computeTargetBox(natW, natH) {
      const maxW = Math.max(320, window.innerWidth - 60);
      const maxH = Math.max(240, window.innerHeight - 150);
      const border = 20;
      const ratio = Math.min((maxW - border) / (natW || 700), (maxH - border) / (natH || 500), 1);
      const width = Math.round((natW || 700) * ratio) + border;
      const height = Math.round((natH || 500) * ratio) + border;
      const top = Math.max(16, Math.round((window.innerHeight - height - 74) / 2));
      return { width, height, top };
    }

    function changeImage(idx) {
      if (!gallery.length || idx < 0 || idx >= gallery.length) return;
      clearTimers();
      activeIdx = idx;

      imageWrap.classList.remove('lb-visible');
      bottomBox.style.display = 'none';

      const target = gallery[activeIdx];
      const src = target.currentSrc || target.src;
      const cap = getCaption(target);

      const preloader = new Image();
      preloader.onload = function() {
        if (!isOpen) return;
        const box = computeTargetBox(preloader.naturalWidth, preloader.naturalHeight);
        let delay = 0;

        // Step 1: Animate HEIGHT & TOP first (400ms swing)
        if (curH !== box.height) {
          center.style.transition = `height ${RESIZE_MS}ms ${SWING}, top ${RESIZE_MS}ms ${SWING}`;
          void center.offsetWidth;
          center.style.height = box.height + 'px';
          center.style.top = box.top + 'px';
          curH = box.height;
          delay += RESIZE_MS;
        }

        // Step 2: Animate WIDTH & MARGIN-LEFT second (400ms swing)
        timers.push(setTimeout(function() {
          if (!isOpen) return;
          let widthDelay = 0;
          if (curW !== box.width) {
            center.style.transition = `width ${RESIZE_MS}ms ${SWING}, margin-left ${RESIZE_MS}ms ${SWING}`;
            void center.offsetWidth;
            center.style.width = box.width + 'px';
            center.style.marginLeft = (-Math.round(box.width / 2)) + 'px';
            curW = box.width;
            widthDelay = RESIZE_MS;
          }

          // Step 3: Fade image in (400ms)
          timers.push(setTimeout(function() {
            if (!isOpen) return;
            lbImg.src = src;
            lbImg.alt = target.alt || '';
            prevLink.hidden = (activeIdx <= 0);
            nextLink.hidden = (activeIdx >= gallery.length - 1);
            imageWrap.classList.add('lb-visible');

            // Step 4: Slide bottom caption bar down (400ms)
            timers.push(setTimeout(function() {
              if (!isOpen) return;
              captionEl.textContent = cap;
              captionEl.style.display = cap ? 'block' : 'none';
              saveLink.href = src;
              numberEl.textContent = gallery.length > 1
                ? `Image ${activeIdx + 1} of ${gallery.length}`
                : '';

              bottomBox.style.width = box.width + 'px';
              bottomBox.style.marginLeft = (-Math.round(box.width / 2)) + 'px';
              bottomBox.style.top = (box.top + box.height) + 'px';
              bottomEl.style.transition = 'none';
              bottomBox.style.display = 'block';
              const bh = bottomEl.offsetHeight || 64;
              bottomEl.style.marginTop = (-bh) + 'px';
              void bottomEl.offsetWidth;
              bottomEl.style.transition = `margin-top ${RESIZE_MS}ms ${SWING}`;
              bottomEl.style.marginTop = '0px';
            }, FADE_MS));
          }, widthDelay));
        }, delay));
      };
      preloader.src = src;
    }

    function openSlimbox(img) {
      gallery = getZoomableImages();
      let idx = gallery.indexOf(img);
      if (idx === -1) { gallery = [img]; idx = 0; }
      isOpen = true;
      clearTimers();

      curW = Math.min(400, window.innerWidth - 40);
      curH = Math.min(400, window.innerHeight - 120);
      const initTop = Math.max(16, Math.round((window.innerHeight - curH - 60) / 2));

      center.style.transition = 'none';
      center.style.width = curW + 'px';
      center.style.height = curH + 'px';
      center.style.top = initTop + 'px';
      center.style.marginLeft = (-Math.round(curW / 2)) + 'px';
      center.style.display = 'block';
      imageWrap.classList.remove('lb-visible');
      bottomBox.style.display = 'none';

      overlay.classList.add('lb-active');
      changeImage(idx);
    }

    function closeSlimbox(e) {
      if (e) e.preventDefault();
      if (!isOpen) return;
      isOpen = false;
      clearTimers();
      imageWrap.classList.remove('lb-visible');
      bottomBox.style.display = 'none';
      center.style.display = 'none';
      overlay.classList.remove('lb-active');
    }

    // Capture-phase click interception on content figures
    document.addEventListener('click', function(e) {
      const img = e.target.closest('main img, .content img, article img');
      if (!img) return;
      if (img.closest('#lbCenter, #lbBottomContainer, .sidebar, nav, header, footer')) return;
      if (img.classList.contains('no-zoom')) return;
      e.preventDefault();
      e.stopPropagation();
      e.stopImmediatePropagation();
      openSlimbox(img);
    }, true);

    overlay.addEventListener('click', closeSlimbox);
    closeLink.addEventListener('click', closeSlimbox);

    prevLink.addEventListener('click', function(e) {
      e.preventDefault();
      if (activeIdx > 0) changeImage(activeIdx - 1);
    });
    nextLink.addEventListener('click', function(e) {
      e.preventDefault();
      if (activeIdx < gallery.length - 1) changeImage(activeIdx + 1);
    });

    document.addEventListener('keydown', function(e) {
      if (!isOpen) return;
      const k = e.key.toLowerCase();
      if (k === 'escape' || k === 'x' || k === 'c') closeSlimbox();
      else if ((k === 'arrowleft' || k === 'p') && activeIdx > 0) changeImage(activeIdx - 1);
      else if ((k === 'arrowright' || k === 'n') && activeIdx < gallery.length - 1) changeImage(activeIdx + 1);
    });

    window.addEventListener('resize', function() {
      if (!isOpen || activeIdx < 0) return;
      const box = computeTargetBox(lbImg.naturalWidth, lbImg.naturalHeight);
      center.style.transition = 'none';
      center.style.width = box.width + 'px';
      center.style.height = box.height + 'px';
      center.style.top = box.top + 'px';
      center.style.marginLeft = (-Math.round(box.width / 2)) + 'px';
      curW = box.width;
      curH = box.height;
      bottomBox.style.width = box.width + 'px';
      bottomBox.style.marginLeft = (-Math.round(box.width / 2)) + 'px';
      bottomBox.style.top = (box.top + box.height) + 'px';
    });
  }

  if (document.readyState === 'loading') {
    document.addEventListener('DOMContentLoaded', initSlimbox);
  } else {
    initSlimbox();
  }
})();
