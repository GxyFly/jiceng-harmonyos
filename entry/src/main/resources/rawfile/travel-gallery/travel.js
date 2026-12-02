const travelGallery = (() => {
  const demo = [
    ['湖畔晨光','瑞士阿尔卑斯','2026-06-12'],
    ['暮色京都','日本京都','2026-04-08'],
    ['地中海岸','意大利南部','2026-08-16'],
    ['山水之间','广西桂林','2026-10-02'],
  ];
  const visibleCards = 5;
  const escape = value=>String(value).replace(/[&<>"']/g,char=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[char]));
  const date = value=>value.replaceAll('-','.');
  const range = row=>date(row.date)+(row.endDate&&row.endDate!==row.date?'–'+date(row.endDate):'');
  const currentCards = new Map();
  let connections = new AbortController();

  function markup(trips) {
    const examples = !trips.length;
    const rows = examples?demo.map(([title,location,date],index)=>({title,location,date,id:'demo-'+index})):trips;
    const slideCount = Math.ceil(visibleCards/rows.length)*rows.length;
    const slides = Array.from({length:slideCount},(_,slot)=>{
      const index=slot%rows.length;
      const row=rows[index];
      const subtitle = row.location+' · '+range(row);
      const image = row.photo
        ? '<img class="trip-photo" src="/api/travel-photo/'+row.photo+'" alt="" draggable="false" '+(index>3?'loading="lazy"':'')+'>'
        : '<span class="trip-photo photo-'+index%4+'" aria-hidden="true"></span>';
      const link = examples?'':' data-module="travel" data-record="'+row.id+'"';
      return '<button type="button" class="trip-cover" data-trip="'+row.id+'"'+link+' aria-label="'+escape(row.title+'，'+subtitle)+'" tabindex="-1">'
        +image+'<span class="trip-scrim" aria-hidden="true"></span><span class="trip-caption"><strong>'+escape(row.title)
        +'</strong><small>'+escape(subtitle)+'</small></span></button>';
    }).join('');
    return '<div class="cardhead"><h2>旅行画廊</h2>'+(examples?'<span class="pill">示例</span>':'')+'</div>'
      +'<div class="travel-stage" data-travel-total="'+rows.length+'" tabindex="0" aria-label="旅行照片画廊"><div class="travel-scene">'+slides+'</div></div>'
      +'<div class="travel-controls" '+(rows.length===1?'hidden':'')+'>'
      +'<button type="button" class="iconbtn" data-travel-nav="-1" aria-label="上一张">‹</button>'
      +'<span class="travel-position" role="status"></span>'
      +'<button type="button" class="iconbtn" data-travel-nav="1" aria-label="下一张">›</button></div>';
  }

  function mount(gallery,signal) {
    const stage = gallery.querySelector('.travel-stage');
    const cards = [...stage.querySelectorAll('.trip-cover')];
    const count = cards.length;
    const total = Number(stage.dataset.travelTotal);
    const key = gallery.closest('.home-grid')?'home':'overview';
    const scope = gallery.querySelector('.travel-position');
    const normalize = value=>((value%count)+count)%count;
    const relative = (index,current)=>normalize(index-current+count/2)-count/2;
    let target = cards.findIndex(card=>card.dataset.trip===currentCards.get(key));
    if (target<0) target=stage.querySelector('[data-trip^="demo-"]')?1:0;
    let progress = target;
    let velocity = 0;
    let gesture;
    let frame = 0;
    let lastFrame = 0;
    let spacing = 1;
    let focusOnArrival = false;
    let ignoreClicksUntil = 0;
    const reducedMotion = matchMedia('(prefers-reduced-motion: reduce)');
    const clamp = (value,min,max)=>Math.max(min,Math.min(max,value));
    const crossfade = document.createElement('div');
    crossfade.className='travel-crossfade';
    crossfade.hidden=true;
    crossfade.inert=true;
    crossfade.setAttribute('aria-hidden','true');
    const layers = Array.from({length:2},()=>{
      const layer=document.createElement('div');
      layer.className='travel-overlap-layer';
      crossfade.append(layer);
      return layer;
    });
    stage.append(crossfade);
    let blendPair;
    let facesByIndex;

    function prepareOverlap(position) {
      // Composite both stacking orders. They differ only where the two faces overlap.
      const left=Math.floor(position);
      const fraction=position-left;
      const visible=fraction>.0001&&fraction<.9999;
      crossfade.hidden=!visible;
      if(!visible) return false;
      const indexes=[normalize(left),normalize(left+1)];
      if(blendPair!==left) {
        blendPair=left;
        facesByIndex=new Map(indexes.map(index=>[index,[]]));
        for(const [foreground,layer] of layers.entries()) {
          const faces=indexes.map((index,offset)=>{
            const face=document.createElement('div');
            face.className='trip-face';
            face.style.zIndex=offset===foreground?'1':'0';
            face.append(...Array.from(cards[index].childNodes,node=>node.cloneNode(true)));
            facesByIndex.get(index).push(face);
            return face;
          });
          layer.replaceChildren(...faces);
        }
      }
      const mix=fraction*fraction*(3-2*fraction);
      crossfade.style.setProperty('--incoming',String(mix));
      return true;
    }

    function draw() {
      const blending=prepareOverlap(progress);
      cards.forEach((card,index)=>{
        const distance = relative(index,progress);
        const magnitude = Math.abs(distance);
        const visible = Math.abs(relative(index,Math.round(progress)))<=(visibleCards-1)/2;
        if(!visible&&card.inert) return;
        const depth = Math.hypot(magnitude,.24)-.24;
        const spread = .66*magnitude+.34*(1-Math.exp(-magnitude*1.65))/(1-Math.exp(-1.65));
        const edge = clamp((2.5-magnitude)/.5,0,1);
        const fade = clamp(1-.16*depth*depth,0,1)*edge*edge*(3-2*edge);
        const faces=blending?facesByIndex.get(index):undefined;
        const geometry=[
          Math.sign(distance)*spread*spacing+'px',
          -depth*104+'px',
          -Math.tanh(distance*.82)*45+'deg',
          1-clamp(depth,0,2.5)*.055,
          clamp(1-magnitude*.62,0,1),
        ];
        const setFace=(node,opacity)=>{
          node.style.setProperty('--x',geometry[0]);
          node.style.setProperty('--z',geometry[1]);
          node.style.setProperty('--tilt',geometry[2]);
          node.style.setProperty('--size',String(geometry[3]));
          node.style.setProperty('--caption-alpha',String(geometry[4]));
          node.style.setProperty('--fade',String(opacity));
        };
        setFace(card,visible&&!faces?fade:0);
        if(faces) for(const face of faces) setFace(face,fade);
        if(card.getAttribute('aria-hidden')!==String(!visible)) {
          card.setAttribute('aria-hidden',String(!visible));
          card.inert=!visible;
        }
      });
    }
    function settle() {
      progress = target;
      velocity = 0;
      lastFrame = 0;
      stage.removeAttribute('data-moving');
      const active = normalize(target);
      currentCards.set(key,cards[active].dataset.trip);
      for(const [index,card] of cards.entries()) {
        card.tabIndex=index===active?0:-1;
        card.setAttribute('aria-current',String(index===active));
      }
      scope.textContent=(active%total+1)+' / '+total;
      draw();
      if(focusOnArrival) cards[active].focus({preventScroll:true});
      focusOnArrival=false;
    }
    function animate(time) {
      frame=0;
      if(lastFrame) {
        const elapsed=Math.min((time-lastFrame)/1000,.045);
        const slices=Math.max(1,Math.ceil(elapsed*120));
        const tick=elapsed/slices;
        for(let index=0;index<slices;index++) {
          velocity+=((target-progress)*132-velocity*24)*tick;
          progress+=velocity*tick;
        }
      }
      if(Math.abs(target-progress)<.002&&Math.abs(velocity)<.025) { settle(); return; }
      lastFrame=time;
      draw();
      frame=requestAnimationFrame(animate);
    }
    function select(next,initialVelocity=0,focus=false) {
      target=next;
      focusOnArrival=focus;
      if(reducedMotion.matches) { cancelAnimationFrame(frame); frame=0; settle(); return; }
      if(initialVelocity) velocity=initialVelocity;
      stage.setAttribute('data-moving','');
      if(!frame) frame=requestAnimationFrame(animate);
    }
    const on = (element,event,handler)=>element.addEventListener(event,handler,{signal});
    on(gallery,'click',event=>{
      const nav = event.target.closest('[data-travel-nav]');
      if(nav) { select(target+Number(nav.dataset.travelNav)); return; }
      const card = event.target.closest('.trip-cover');
      if(!card) return;
      if(performance.now()<ignoreClicksUntil) { event.stopPropagation(); return; }
      const index = cards.indexOf(card);
      if(index!==normalize(target)||stage.hasAttribute('data-moving')) {
        event.stopPropagation();
        const nearest=Math.round(progress);
        select(nearest+relative(index,nearest));
      }
    });
    on(stage,'keydown',event=>{
      const step = event.key==='ArrowLeft'?-1:event.key==='ArrowRight'?1:0;
      if(!step) return;
      event.preventDefault();
      select(target+step,0,event.target!==stage);
    });
    on(stage,'pointerdown',event=>{
      if(!event.isPrimary||event.button!==0) return;
      gesture={id:event.pointerId,x:event.clientX,y:event.clientY,base:progress,samples:[{x:event.clientX,time:event.timeStamp}]};
    });
    on(stage,'pointermove',event=>{
      if(gesture?.id!==event.pointerId) return;
      const dx=event.clientX-gesture.x;
      const dy=event.clientY-gesture.y;
      if(!gesture.axis && Math.max(Math.abs(dx),Math.abs(dy))>=8) {
        gesture.axis=Math.abs(dx)>Math.abs(dy)?'x':'y';
        if(gesture.axis==='x') {
          cancelAnimationFrame(frame);
          frame=0;
          velocity=0;
          lastFrame=0;
          gesture.base=progress;
          stage.setAttribute('data-dragging','');
          stage.setPointerCapture(event.pointerId);
        }
      }
      if(gesture.axis!=='x') return;
      const samples=gesture.samples;
      samples.push({x:event.clientX,time:event.timeStamp});
      while(samples.length>2&&event.timeStamp-samples[0].time>105) samples.shift();
      progress=gesture.base+clamp(-dx/spacing,-3,3);
      if(reducedMotion.matches) return;
      if(!frame) frame=requestAnimationFrame(()=>{frame=0;draw();});
    });
    function release(event) {
      if(gesture?.id!==event.pointerId) return;
      if(event.type==='lostpointercapture'&&event.target!==stage) return;
      const {axis,samples}=gesture;
      gesture=undefined;
      if(axis!=='x') return;
      cancelAnimationFrame(frame);
      frame=0;
      ignoreClicksUntil=performance.now()+260;
      stage.removeAttribute('data-dragging');
      const first=samples[0];
      const last=samples.at(-1);
      const fresh=event.type==='pointerup'&&event.timeStamp-last.time<105;
      const speed=fresh?(last.x-first.x)/Math.max(16,last.time-first.time):0;
      const launch=Math.abs(speed)>.52 ? clamp(-speed*1000/spacing,-13,13) : 0;
      select(Math.round(progress+launch*.18),launch);
    }
    for(const event of ['pointerup','pointercancel','lostpointercapture']) on(stage,event,release);
    on(stage,'pointerleave',event=>{if(!gesture?.axis) release(event);});
    function resize() {
      spacing=Math.max(1,cards[0].offsetWidth*(stage.clientWidth<520?.45:.54));
      if(!reducedMotion.matches||!gesture) draw();
    }
    const observer = new ResizeObserver(resize);
    observer.observe(stage);
    signal.addEventListener('abort',()=>{observer.disconnect();cancelAnimationFrame(frame);},{once:true});
    resize();
    settle();
  }

  function connect(root) {
    connections.abort();
    connections=new AbortController();
    for(const gallery of root.querySelectorAll('.travel-gallery')) mount(gallery,connections.signal);
  }
  return {markup,connect,range};
})();
