/* 여행AI비서 Service Worker — 오프라인 캐시 */
const CACHE = 'travel-ai-v11';
const ASSETS = [
  './',
  './index.html',
  './manifest.json',
  './icon-192.png',
  './icon-512.png',
];

/* 설치: 핵심 파일 캐시 */
self.addEventListener('install', e => {
  e.waitUntil(
    caches.open(CACHE).then(c => c.addAll(ASSETS)).then(() => self.skipWaiting())
  );
});

/* 활성화: 구 캐시 정리 */
self.addEventListener('activate', e => {
  e.waitUntil(
    caches.keys().then(keys =>
      Promise.all(keys.filter(k => k !== CACHE).map(k => caches.delete(k)))
    ).then(() => self.clients.claim())
  );
});

/* 요청: 캐시 우선, 없으면 네트워크 */
self.addEventListener('fetch', e => {
  /* 이 사이트의 GET 요청만 캐시 처리. 문의 전송(POST)·외부 서버 요청은 그대로 통과 */
  if (e.request.method !== 'GET' || new URL(e.request.url).origin !== location.origin) return;
  /* 예전 GitHub Pages 주소에서 화면을 열면 Vercel 주소로 이동 (설치된 앱도 포함) */
  if (location.hostname === 'hwanee-user.github.io' && e.request.mode === 'navigate') {
    const u = new URL(e.request.url);
    e.respondWith(Response.redirect('https://ai-travel-one.vercel.app' + u.pathname.replace(/^\/ai-travel/, '') + u.search, 302));
    return;
  }
  e.respondWith(
    caches.match(e.request).then(cached => {
      if (cached) return cached;
      return fetch(e.request).then(res => {
        /* 성공한 응답은 캐시에 추가 저장 */
        if (res && res.status === 200 && res.type === 'basic') {
          const clone = res.clone();
          caches.open(CACHE).then(c => c.put(e.request, clone));
        }
        return res;
      }).catch(() => caches.match('./index.html'));
    })
  );
});
