const galleryElement = document.querySelector('.travel-gallery');
const photoOrigin = 'https://travel.localhost';

window.showTravelGallery = function (entries, home) {
  document.body.classList.toggle('home-grid', home);
  const rows = entries.map(row => ({
    id: encodeURIComponent(row.id),
    title: row.title,
    location: row.location,
    date: row.date,
    endDate: row.endDate,
    photo: /^[a-f\d]{8}(?:-[a-f\d]{4}){3}-[a-f\d]{12}$/i.test(row.photo) ? row.photo : ''
  }));
  // Keep the website renderer intact. Resolve its image routes inside the app
  // before attaching nodes, so the browser never starts a second image request.
  const template = document.createElement('template');
  template.innerHTML = travelGallery.markup(rows);
  const defaults = new Map(rows.map((row, index) => [row.id, index % 4]));
  for (const photo of template.content.querySelectorAll('img.trip-photo')) {
    photo.dataset.fallback = defaults.get(photo.closest('button').dataset.trip);
    photo.src = photoOrigin + photo.getAttribute('src');
  }
  galleryElement.replaceChildren(template.content);
  travelGallery.connect(document);
};

galleryElement.addEventListener('error', event => {
  const photo = event.target;
  if (!(photo instanceof HTMLImageElement)) return;
  const fallback = document.createElement('span');
  fallback.className = 'trip-photo photo-' + photo.dataset.fallback;
  fallback.setAttribute('aria-hidden', 'true');
  photo.replaceWith(fallback);
}, true);

document.addEventListener('click', event => {
  const card = event.target.closest('.trip-cover[data-record]');
  if (card) window.travelHost.openRecord(decodeURIComponent(card.dataset.record));
});
