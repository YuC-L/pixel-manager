// Desktop runs on a fixed local WebView2 mapping. Only explicit web mode has an HTTP endpoint.
(()=>{
'use strict'
const desktop=location.origin==='https://pixel-manager813.invalid'&&location.pathname==='/index.html'&&!!window.chrome?.webview
if(!desktop&&(location.protocol!=='http:'||location.hostname!=='127.0.0.1'))return
const $=s=>document.querySelector(s),embedded=desktop?location.search!=='?mode=chat':location.hash.startsWith('#term-'),token=desktop?'':location.hash.slice(embedded?6:1)
if(!desktop&&!/^[0-9a-f]{64}$/.test(token)){
 document.body.textContent='找不到工作階段，請回 PowerShell 啟動經理。'
 throw Error('No Pixel Manager session')
}
let listener,cache,lastText='',gone=false,ver=-1,timer=0,pip=null,stage=null,busy=false
const enabled843=true
const shell=$('#shell')
const item=(tag,text,cls='')=>{const x=document.createElement(tag);x.className=cls;x.textContent=text;return x}
const btn=(label,fn)=>{const x=item('button',label,'secondary');x.type='button';x.onclick=async()=>{x.disabled=true;try{await fn()}catch(e){showError(e.message)}finally{x.disabled=false}};return x}
function send(data){listener?.({data})}
function showError(msg){let note=$('#to81');if(!note){note=item('div','','warn81');note.id='to81';shell.prepend(note)}note.textContent=msg;clearTimeout(timer);timer=setTimeout(()=>note.remove(),7000)}
let nativePaste843=false
let serial=0
const waiting=new Map()
if(desktop)window.chrome.webview.addEventListener('message',({data:m})=>{
 if(m?.nativePaste843===true&&embedded&&window===window.top){nativePaste843=true;return}
 if(m?.close845&&enabled843){
  if(!busy834&&!saving84&&!gone)closeQuestion845().then(ok=>{if(ok)window.chrome.webview.postMessage('pm845:close')})
  return
 }
 if(typeof m?.mini==='boolean'){send({type:'mini',value:m.mini});if(!m.mini)requestAnimationFrame(()=>focus815(true));return}
 const req=waiting.get(m?.serial)
 if(!req)return
 clearTimeout(req.id);waiting.delete(m.serial)
 if(m.error)req.reject(Error(m.error));else req.resolve(m.data)
})
function viaWindow(body){
 return new Promise((resolve,reject)=>{
  if(waiting.size>=72){reject(Error('視窗忙碌中，請稍候。'));return}
  const n=++serial
  const id=setTimeout(()=>{waiting.delete(n);reject(Error('視窗回應逾時。'))},24000)
  waiting.set(n,{id,resolve,reject})
  try{window.chrome.webview.postMessage({serial:n,body})}
  catch(err){clearTimeout(id);waiting.delete(n);reject(err)}
 })
}
async function api(payload){
 if(desktop)return viaWindow(payload)
 const ac=new AbortController(),timeout=setTimeout(()=>ac.abort(),24000)
 try{
  const r=await fetch('/api',{method:'POST',cache:'no-store',credentials:'omit',redirect:'error',headers:{'Content-Type':'application/json','X-Pixel':token},body:JSON.stringify(payload),signal:ac.signal})
  if(!r.ok)throw Error('請重新由 PowerShell 啟動經理。')
  const result=await r.json()
  if(result.error)throw Error(result.error)
  return result.data
 }finally{clearTimeout(timeout)}
}
// Left pane reuses the terminal + Fit/Unicode addons already included in app.js.
const page=Array.from(crypto.getRandomValues(new Uint8Array(16)),b=>b.toString(16).padStart(2,'0')).join('')
let terminal=null,pending=null,seq=0,queued=0,keys=[],wake=0,awake=false,halted=false,clientError='',nextTry=0,noticeAt=0
let dims={cols:110,rows:34}
const encode=new TextEncoder()
// One scrollbar per xterm, including the incoming manager during a hand-off.
// Read the live viewport. Do not mirror the transcript or inject CLI keystrokes.
// Clipboard actions belong only to the visible xterm. Never send Enter.
let clipSerial841=0
function clipActive841(){
 return side83?.shown?side83.t:terminal
}
function clipReady841(host){
 return !!host && host===clipActive841() && host.root83.isConnected && !host.root83.inert &&
  !gone && !halted && !clientError && !hold82 && !inCommit83 && !shutting83 &&
  !(side83?.shown && side83.broken) && !host.term.options.disableStdin && !document.querySelector('dialog[open]')
}
function clipFallback841(host,selection){
 if(!clipReady841(host))return
 const copy=selection!==undefined
 const dialog=item('dialog','','clipDialog841')
 const title=item('strong',copy?'複製已選取的文字':'手動貼上文字')
 const hint=item('p',copy?'按 Ctrl+C 複製，再關閉此視窗。':'請在下方按 Ctrl+V，確認內容後再按「帶入終端」。')
 const field=item('textarea','','clipArea841')
 field.spellcheck=false;field.readOnly=copy;field.value=selection||''
 field.setAttribute('aria-label',title.textContent)
 const close=item('button',copy?'關閉':'取消','secondary')
 close.type='button';close.onclick=()=>dialog.close()
 dialog.setAttribute('aria-label',title.textContent)
 dialog.append(title,hint,field,close)
 const serial=clipSerial841
 if(!copy){
  const add=item('button','帶入終端','secondary')
  add.type='button';add.onclick=()=>{
   const value=field.value;dialog.close()
   if(serial===clipSerial841)clipPut841(host,value)
  }
  dialog.append(add)
 }
 dialog.onkeydown=e=>e.stopPropagation()
 dialog.onclose=()=>{field.value='';dialog.remove();if(clipReady841(host))host.term.focus()}
 document.body.append(dialog);dialog.showModal()
 field.focus();if(copy)field.select()
}
async function clipPut841(host,text){
 if(!clipReady841(host)||!text)return
 if(/[\x00-\x08\x0b\x0c\x0e-\x1f\x7f-\x9f]/.test(text))return showError('內容含有終端控制字元，已停止貼上。')
 if(encode.encode(text).length>120000)return showError('內容超過 120 KB，請分段貼上。')
 if(!host.term.modes.bracketedPasteMode&&/[\r\n]/.test(text)){
  if(!await choose845('以單行貼上？','目前終端未開啟多行貼上。換行會改成空格，內容不會自動送出。','帶入終端',{sample:text.replace(/[\r\n]+/g,' ').slice(0,600)}))return
  text=text.replace(/[\r\n]+/g,' ')
 }
 if(clipReady841(host)){host.term.focus();host.term.paste(text)}
}
async function clipAction841(host,copy){
 if(!clipReady841(host))return
 const serial=++clipSerial841
 const selection=copy?(selected846()||host.term.getSelection()):undefined
 if(copy&&!selection){showError('請先反白文字。全螢幕模式可按住 Shift 拖曳選取。');return}
 try{
  if(copy){
   await navigator.clipboard.writeText(selection)
   if(serial===clipSerial841&&clipReady841(host)){
    if(host.term.getSelection()===selection)host.term.clearSelection()
    host.term.focus()
   }
  }
  else{
   const text=await navigator.clipboard.readText()
   if(serial===clipSerial841&&clipReady841(host)&&document.hasFocus()){
    if(text)clipPut841(host,text);else showError('剪貼簿沒有純文字。')
   }
  }
 }catch{if(serial===clipSerial841&&document.hasFocus())clipFallback841(host,selection)}
}
// WebView2 can use its own Paste command even if async clipboard access is
// unavailable. Limit it to the trusted secondary click, never an app RPC.
// Point Chromium's native context-menu hit test at an editable text target.
// Only a trusted paste event can contribute text. Never send Enter.
function rightPaste843(host,e){
 if(!desktop||!nativePaste843||!e.isTrusted||e.button!==2||!document.hasFocus()||!clipReady841(host))return false
 const field=document.createElement('textarea'),serial=++clipSerial841
 field.tabIndex=-1;field.spellcheck=false;field.autocomplete='off'
 field.setAttribute('aria-label','終端貼上')
 field.style.cssText='position:fixed;opacity:0;z-index:2147483647;width:24px;height:24px;padding:0;margin:0;resize:none;left:'+(e.clientX-12)+'px;top:'+(e.clientY-12)+'px'
 let active=true,timeout
 function finish(retry=false,text=''){
  if(!active)return
  active=false;clearTimeout(timeout)
  const current=serial===clipSerial841&&clipReady841(host)&&document.hasFocus()&&document.activeElement===field
  field.value='';field.remove()
  try{window.chrome.webview.postMessage('pm843:disarmPaste')}catch{}
  if(!current)return
  host.term.focus()
  if(retry)clipAction841(host,false)
  else if(text)clipPut841(host,text)
 }
 field.addEventListener('paste',event=>{
  event.stopImmediatePropagation();event.preventDefault()
  if(!event.isTrusted)return
  const text=event.clipboardData?.getData('text/plain')||''
  finish(false,text)
  if(!text&&serial===clipSerial841)showError('剪貼簿沒有純文字。')
 },true)
 field.addEventListener('blur',()=>finish())
 field.addEventListener('keydown',event=>{
  event.stopImmediatePropagation()
  if(event.isTrusted&&event.ctrlKey&&event.key.toLowerCase()==='v')return
  event.preventDefault();finish()
 },true)
 field.addEventListener('beforeinput',event=>event.preventDefault())
 document.body.append(field);field.focus({preventScroll:true})
 if(document.activeElement!==field){finish();return false}
 try{window.chrome.webview.postMessage('pm843:armPaste')}catch{finish();return false}
 timeout=setTimeout(()=>finish(true),650)
 return true
}
function installClipboard841(host){
 const root=host.root83,term=host.term
 // Capture right click before xterm moves the selection, including in mouse-aware TUIs.
 let handled=false
 const consume=e=>{e.preventDefault();e.stopImmediatePropagation()}
 root.addEventListener('mousedown',e=>{
  if(e.button!==2||!e.isTrusted||!term.element.contains(e.target))return
  const tracking=term.modes.mouseTrackingMode
  const copy=term.hasSelection()
  handled=enabled843||copy||e.shiftKey||!tracking||tracking==='none'
  if(!handled)return
  consume(e)
  if(clipReady841(host)){
   term.focus()
   if(!copy&&rightPaste843(host,e))return
   clipAction841(host,copy)
  }
 },true)
 root.addEventListener('mouseup',e=>{
  if(e.button===2&&handled){consume(e);handled=false}
 },true)
 root.addEventListener('contextmenu',e=>{
  if(term.element.contains(e.target))consume(e)
 },true)
 root.addEventListener('keydown',e=>{
  if(!e.isTrusted||e.isComposing||e.keyCode===229||e.altKey||e.metaKey||!term.element.contains(e.target))return
  const k=e.key.toLowerCase()
  const insert=k==='insert'&&e.ctrlKey!==e.shiftKey
  const copy=e.ctrlKey&&(k==='c'||insert)
  if(!copy&&!(e.ctrlKey&&k==='v')&&!(e.shiftKey&&insert))return
  if(copy&&k==='c'&&!term.hasSelection()&&!e.shiftKey)return
  e.stopImmediatePropagation()
  if(!clipReady841(host)||e.repeat){e.preventDefault();return}
  // Ctrl+V uses the trusted paste event and works without a clipboard read grant.
  if(k==='v'&&!e.shiftKey){++clipSerial841;return}
  e.preventDefault()
  clipAction841(host,copy)
 },true)
 root.addEventListener('paste',e=>{
  if(!term.element.contains(e.target))return
  e.stopImmediatePropagation();e.preventDefault()
  ++clipSerial841
  if(!e.isTrusted||!clipReady841(host))return
  const text=e.clipboardData?.getData('text/plain')
  if(text)clipPut841(host,text)
  else showError('無法取得純文字，請使用上方的「貼上」。')
 },true)
 if($('#clipTools841'))return
 const buttons=item('span','','clipTools841')
 buttons.id='clipTools841'
 for(const copy of [true,false]){
  const b=item('button',copy?'複製':'貼上','clipBtn841')
  b.type='button'
  b.title=copy?'反白後按右鍵複製 · Ctrl+C、Ctrl+Shift+C、Ctrl+Insert':'無反白時按右鍵貼上 · Ctrl+V、Ctrl+Shift+V、Shift+Insert'+(enabled843?'':'。程式接管滑鼠時按 Shift+右鍵')
  b.addEventListener('mousedown',e=>e.preventDefault())
  b.onclick=e=>{if(e.isTrusted)clipAction841(clipActive841(),copy)}
  buttons.append(b)
 }
 if(enabled843){
  const fold=item('button','摺疊指令','clipBtn841')
  fold.type='button';fold.title='閱讀最近的終端輸出，按指令查看原文'
  fold.setAttribute('aria-pressed','false')
  fold.onclick=()=>toggleReader846(fold)
  buttons.append(fold)
 }
 $('#connection').before(buttons)
}

function mountRail834(host){
 installClipboard841(host)
 watchTerminal846(host)
 const term=host.term,root=host.root83
 const rail=item('div','','rail834'),thumb=item('span','','thumb834')
 const id='screen834-'+(++screen834)
 term.element.id=id
 rail.tabIndex=0
 rail.setAttribute('role','scrollbar')
 rail.setAttribute('aria-controls',id)
 rail.setAttribute('aria-orientation','vertical')
 rail.setAttribute('aria-label','左欄終端機捲動紀錄')
 rail.setAttribute('aria-valuemin','0')
 rail.append(thumb);root.append(rail)
 let raf=0,drag=null,disposed=false,prior=''
 function sizes(){
  const b=term.buffer.active,max=b.type==='normal'?b.baseY:0
  const height=rail.clientHeight,at=Math.min(b.viewportY,max)
  const h=max?Math.min(height,Math.max(36,Math.round(height*term.rows/(max+term.rows)))):height
  return {max,at,h,run:height-h,alt:b.type!=='normal'}
 }
 function render(){
  raf=0
  if(disposed)return
  const {max,at,h,run,alt}=sizes()
  const tag=[max,at,h,run,alt].join('/')
  if(tag===prior)return
  prior=tag
  thumb.style.height=h+'px'
  thumb.style.transform='translateY('+(max?Math.round(at/max*run):0)+'px)'
  rail.setAttribute('aria-disabled',String(!max))
  rail.setAttribute('aria-valuemax',String(max))
  rail.setAttribute('aria-valuenow',String(at))
  rail.setAttribute('aria-valuetext',!max?(alt?'全螢幕模式':'尚無可捲動內容'):at===max?'已達最新一行':'距離底部 '+(max-at)+' 行')
  rail.title=max?'上下拖曳，或點滑軌翻頁。拖到底部可跟隨新輸出。':alt?'此畫面由終端程式控制，離開全螢幕選單後可繼續上翻。':'內容超過一頁後，可拖曳滑塊查看歷史。'
  rail.tabIndex=max?0:-1
 }
 const schedule=()=>{if(!disposed&&!raf)raf=requestAnimationFrame(render)}
 const resize=new ResizeObserver(schedule)
 resize.observe(rail)
 const subs=[term.onScroll(schedule),term.onResize(schedule),term.onWriteParsed?.(schedule),term.buffer.onBufferChange?.(schedule)]
 function go(n){
  const m=sizes()
  if(!m.max)return
  term.scrollToLine(Math.min(m.max,Math.max(0,Math.round(n))))
  schedule()
 }
 const pageBy=()=>Math.max(1,term.rows-2)
 rail.addEventListener('pointerdown',e=>{
  if(e.button!==0||drag||!e.isPrimary)return
  e.preventDefault();e.stopPropagation()
  const m=sizes()
  if(!m.max)return
  const box=thumb.getBoundingClientRect()
  if(e.clientY<box.top||e.clientY>=box.bottom){go(m.at+(e.clientY<box.top?-1:1)*pageBy());return}
  rail.setPointerCapture(e.pointerId)
  drag={id:e.pointerId,offset:e.clientY-box.top}
  rail.classList.add('drag834')
 })
 rail.addEventListener('pointermove',e=>{
  if(!drag||drag.id!==e.pointerId)return
  const m=sizes()
  if(m.run>0)go((e.clientY-rail.getBoundingClientRect().top-drag.offset)*m.max/m.run)
 })
 const end=e=>{
  if(drag&&drag.id===e.pointerId){drag=null;rail.classList.remove('drag834')}
 }
 for(const evt of ['pointerup','pointercancel','lostpointercapture'])rail.addEventListener(evt,end)
 rail.addEventListener('wheel',e=>{
  if(!e.deltaY||e.ctrlKey||e.metaKey||!sizes().max)return
  e.preventDefault();e.stopPropagation()
  const n=e.deltaMode===2?pageBy():e.deltaMode===1?Math.abs(e.deltaY):Math.max(1,Math.round(Math.abs(e.deltaY)/32))
  go(sizes().at+Math.sign(e.deltaY)*n)
 },{passive:false})
 rail.addEventListener('keydown',e=>{
  if(e.ctrlKey||e.altKey||e.metaKey)return
  const {at,max}=sizes()
  const targets={ArrowUp:at-1,ArrowDown:at+1,PageUp:at-pageBy(),PageDown:at+pageBy(),Home:0,End:max}
  if(e.key==='Escape'){e.preventDefault();e.stopPropagation();term.focus();return}
  if(!Object.hasOwn(targets,e.key))return
  e.preventDefault();e.stopPropagation();go(targets[e.key])
 })
 const original=host.dispose.bind(host)
 host.dispose=()=>{
  if(disposed)return
  disposed=true
  if(raf)cancelAnimationFrame(raf)
  resize.disconnect()
  for(const sub of subs)sub?.dispose()
  rail.remove();original()
 }
 render()
}
let screen834=0

function mountTerminal(factory){
 shell.replaceChildren()
 shell.classList.add('interactive81')
 const root=item('div','','pty81')
 const note=item('div','','ptyNote81')
 note.setAttribute('aria-live','polite')
 note.hidden=true;shell.append(root,note)
 $('#left .sub').textContent='原生終端機'
 $('#left .bar').addEventListener('click',ev=>{if(!ev.target.closest('button,a'))focus815(true)})
 spawn83=factory
 terminal=factory('left',root)
 terminal.root83=root
 mountRail834(terminal)
 root.addEventListener('pointerdown',ev=>{
  if(ev.button===0&&!ev.target.closest('button,a'))focus815(true)
 })
 window.addEventListener('focus',focusLater815)
 document.addEventListener('visibilitychange',()=>{if(!document.hidden)focusLater815()})
 focusLater815()
 terminal.term.onBinary?.(s=>enqueue(Uint8Array.from(s,c=>c.charCodeAt(0))))
 setSize(terminal.dims())
 return terminal
}
function banner(text){
 const note=$('.ptyNote81');if(!note)return
 note.hidden=!text;note.textContent=text
}
function offerFallback(data){
 const head=data.source==='codex'?'Codex 已結束（'+data.code+'）':'網頁終端連線中斷'
 banner(head+' '+data.reason)
 const note=$('.ptyNote81'),choices=item('div','','recovery81')
 const back=btn('改用一般對話',async()=>{
  const res=await api({op:'fallback',page})
  if(desktop)return
  if(!res.switched)throw Error('切換尚未完成。')
  gone=true
  history.replaceState(null,'','/#'+token)
  location.reload()
 })
 back.id='fallback81'
 const quit=btn('結束',async()=>{
  if(!await closeQuestion845())return
  await api({op:'quit'});stopPage()
 })
 choices.append(back,quit)
 note.append(item('div','切換後會保留看板，另開一般對話。終端輸入不會重送。'),choices)
 $('#connection').textContent='終端已中斷'
}
function setSize(m){
 dims={cols:Math.max(15,Math.min(600,m.cols||110)),rows:Math.max(4,Math.min(260,m.rows||34))}
 if(terminal) kick()
}
function enqueue(buf){
 if(hold82)return
 if(halted||gone||clientError||!buf.length)return
 if(queued+buf.length>2097152){banner('貼上內容過長，請分段傳送並檢查輸入區。');return}
 keys.push(buf);queued+=buf.length
 if(terminal)kick()
}
function takeKeys(){
 const part=new Uint8Array(Math.min(queued,24576))
 let p=0
 while(p<part.length){
  const a=keys[0],n=Math.min(a.length,part.length-p)
  part.set(a.subarray(0,n),p);p+=n;queued-=n
  if(n===a.length)keys.shift();else keys[0]=a.subarray(n)
 }
 return btoa(String.fromCharCode(...part))
}
function kick(delay=0){
 if(awake||gone||halted||!terminal)return
 clearTimeout(wake)
 wake=setTimeout(exchange,delay)
}
// Keep the browser wire format independent of PowerShell's empty/singleton array handling.
const product815=$('#left strong').textContent.trim().startsWith('Claude')?'ccx':'cx'
let seenOutput815=false
function focus815(force=false){
 if(!embedded||!terminal||gone||halted||document.querySelector('dialog[open]'))return
 const a=document.activeElement
 if(!force&&a&&a!==document.body&&a!==document.documentElement&&!shell.contains(a))return
 const target=side83?.shown?side83.t:terminal
 if(!target.term.textarea?.matches(':focus'))target.term.focus()
}
function focusLater815(){requestAnimationFrame(()=>focus815())}
function wireFrames815(data){
 if(!data||typeof data!=='object')throw Error('PM-F1')
 let frames=data.vt
 if(typeof frames==='string')frames=frames?frames.split(','):[]
 else if(frames===undefined){
  frames=data.frames??[]
  if(typeof frames==='string')frames=frames?[frames]:[]
  if(!Array.isArray(frames)&&Array.isArray(frames?.value))frames=frames.value
 }
 if(!Array.isArray(frames))throw Error('PM-F1')
 return frames.map(x=>{
  if(typeof x!=='string'||x.length>43692||x.length%4||!/^[A-Za-z0-9+/]*={0,2}$/.test(x))throw Error('PM-F2')
  try{return Uint8Array.from(atob(x),ch=>ch.charCodeAt(0))}catch{throw Error('PM-F2')}
 })
}
function cause815(err){
 const msg=String(err?.message||'')
 if(msg.startsWith('終端已有連線'))return 'PM-B1　另一個視窗仍連著終端。請回原視窗，或等候 8 秒。'
 if(msg.startsWith('視窗回應逾時'))return 'PM-W1　桌面視窗未收到經理回應。'
 if(msg.startsWith('視窗忙碌中'))return 'PM-W2　桌面傳輸佇列已滿。'
 if(msg.startsWith('終端識別碼無效'))return 'PM-P1　終端識別碼無效。'
 if(msg.startsWith('終端封包序號無效'))return 'PM-P2　封包序號格式不符。'
 if(msg.startsWith('終端輸入格式無效'))return 'PM-P3　輸入格式無效。'
 if(msg.startsWith('終端尺寸無效'))return 'PM-P4　視窗尺寸不符。'
 if(msg.startsWith('本工作階段未啟用')||msg.startsWith('已切換到一般對話'))return 'PM-P5　本次工作階段沒有連接終端。'
 if(msg.includes('輸入順序')||msg.includes('接手')||msg==='PM-S1')return 'PM-S1　終端序號不同步，已停止送出按鍵。'
 if(msg==='PM-F1')return 'PM-F1　無法辨認終端回傳的格式。'
 if(msg==='PM-F2')return 'PM-F2　終端輸出資料不完整。'
 if(msg==='PM-F3')return 'PM-F3　終端畫面無法更新。'
 if(/^PM-H[0-9]{1,4}\/[A-Za-z0-9_]{1,60}$/.test(msg))return msg+'　經理處理終端封包時發生錯誤。'
 if(!desktop)return 'PM-N1　本機網頁連線失敗。'
 if(err?.name==='DataCloneError')return 'PM-W3　視窗無法傳送終端資料。'
 return 'PM-W4　視窗與經理之間的終端通訊失敗。'
}
function showCause815(why){
 $('#connection').textContent=halted?'終端暫停':'重新連線中'
 banner(why+(halted?' 請先關閉此視窗，再用 '+product815+' -Manager -Tab 或 -Web。':' 正在重新連線，已暫停輸入。'))
}
async function exchange(){
 if(awake||halted||gone||hold82)return
 awake=true
 let delay=document.hidden?350:80
 try{
  if(!pending)pending={op:'term',format:'vt815',page,seq:++seq,...dims,keys:takeKeys()}
  const data=await api(pending)
  if(!data||data.seq!==pending.seq)throw Error('PM-S1')
  const chunks=wireFrames815(data)
  if(data.probe817===true){
   // Isolated -Check window. Require several real desktop replies before
   // marking the pane ready, including a short reply immediately after a
   // large one. No command, keystroke or model request is issued.
   halted=true
   const probe=(text)=>new Promise(resolve=>terminal.term.write(text,resolve))
   try{
    if(!desktop||pending.seq!==1||pending.keys||chunks.length!==1||new TextDecoder().decode(chunks[0])!=='PM817')throw Error('initial')
    await probe(chunks[0])
    if(terminal.term.buffer.active.getLine(0)?.translateToString(true)!=='PM817')throw Error('screen')
    for(const [i,expected] of [[2,'0123456789abcdef'.repeat(768)+'終端'],[3,''],[4,'-OK']]){
     const a=await viaWindow({...pending,seq:i,keys:''})
     if(!a?.probe817||a.seq!==i)throw Error('order')
     const parts=wireFrames815(a)
     if(parts.length!==(expected?1:0)||(expected&&new TextDecoder().decode(parts[0])!==expected))throw Error('frame')
     if(i===4)await probe(parts[0])
    }
    if(terminal.term.buffer.active.getLine(0)?.translateToString(true)!=='PM817-OK')throw Error('display')
    window.chrome.webview.postMessage('pm817:displayed')
   }catch{window.chrome.webview.postMessage('pm817:failed')}
   return
  }

  pending=null;nextTry=0
  if(clientError){
   clientError='';banner('')
   terminal.term.options.disableStdin=false
   $('#connection').textContent='互動終端'
   focusLater815()
  }
  try{for(const bytes of chunks)terminal.term.write(bytes)}catch{throw Error('PM-F3')}
  if(chunks.length&&!seenOutput815){seenOutput815=true;focusLater815()}
  if(data.ended){
   halted=true
   if(data.code===0){stopPage();return}
   terminal.term.options.disableStdin=true
   offerFallback(data)
   return
  }
  if(data.warning){banner(data.warning);setTimeout(()=>{if(!halted&&!clientError)banner('')},6000)}
  if(chunks.length) delay=10
  if(queued)delay=0
 }catch(e){
  clientError=cause815(e)
  if(!nextTry)nextTry=Date.now()
  // Only the original in-flight request can be retried, with the identical
  // sequence. Discard unsent keypresses. Never type into the fallback UI.
  keys=[];queued=0
  terminal.term.options.disableStdin=true
  if(/^PM-(S1|F[123]|P[1-5]|H\d)/.test(clientError)||Date.now()-nextTry>30000)halted=true
  showCause815(clientError)
  delay=900
 }finally{awake=false;kick(delay)}
}

function showNotice(d){
 const latest=[...d.messages].reverse().find(m=>m.who==='系統')
 if(latest&&latest.at>noticeAt){
  noticeAt=latest.at
  showError(latest.text)
 }
}


function stopPage(){
 gone=true
 if(embedded){
  clearTimeout(wake)
  document.addEventListener('keydown',e=>e.stopImmediatePropagation(),true)
  terminal?.dispose()
 }
 if(!desktop){location.hash='';history.replaceState(null,'','/')}
 document.body.replaceChildren(item('main','經理與看板已結束，可以關閉此分頁。','end81'))
 pip?.close()
 if(!desktop)try{window.close()}catch{}
}
const log=item('section','','log81'),input=document.createElement('textarea'),form=item('form','','form81')
log.setAttribute('aria-label','工作對話')
input.id='question81';input.rows=2;input.maxLength=30000;input.placeholder='告訴經理專案名稱和任務內容…'
const sendBtn=btn('送出  ↵',submit),hint=item('small','Enter 送出    ·    Shift + Enter 換行    ·    /exit 結束')
sendBtn.id='submit81'
const line=item('div','','line81');line.append(hint,sendBtn)
form.append(input,line);shell.append(log,form)
form.onsubmit=e=>{e.preventDefault();submit()}
input.onkeydown=e=>{if(e.key==='Enter'&&!e.isComposing&&!e.shiftKey&&e.keyCode!==229){e.preventDefault();submit()}}
async function submit(){
 const value=input.value.trim()
 if(!value||busy||gone)return
 if(value==='/exit'&&(cache?.work||cache?.managerState==='working'||cache?.queue)&&!await closeQuestion845())return
 if(value==='/model'){input.value='';$('#dots').click();[...document.querySelectorAll('.menurow')].find(x=>x.textContent.includes('模型與推理'))?.click();return}
 busy=true;sendBtn.disabled=true
 try{
  const res=await api({op:'chat',value})
  if(res.quit){stopPage();return}
  input.value='';ver=-1;input.focus()
 }catch(e){showError(e.message)}
 finally{busy=false;sendBtn.disabled=false}
}
function prose(msg){
 const el=item('div','','prose81')
 for(const row of msg.split('\n')){
  const m=row.match(/^#{1,5}\s*(.+)/)
  if(m)el.append(item('h4',m[1]))
  else if(row.trim()==='')el.append(document.createElement('br'))
  else{
   const line=item('div','')
   row.split(/(\*\*.+?\*\*|`[^`]+`)/g).forEach(str=>{
    if(str.startsWith('**'))line.append(item('strong',str.slice(2,-2)))
    else if(str.startsWith('`')&&str.endsWith('`'))line.append(item('code',str.slice(1,-1)))
    else line.append(document.createTextNode(str))
   })
   el.append(line)
  }
 }
 return el
}
function renderChat(d){
 const sig=JSON.stringify([d.messages,d.managerState,d.native])
 if(lastText===sig)return
 lastText=sig;const follow=log.scrollTop+log.clientHeight+80>=log.scrollHeight
 log.replaceChildren()
 if(!d.messages.length){
  const hello=item('section','','hello81')
  hello.append(item('span','PIXEL MANAGER    /    '+d.vendor.toUpperCase()),item('h2',d.native?'原生終端已開啟':'今天想處理什麼任務？'))
  hello.append(item('p',d.native?'請在原生終端和迪西對話，右側可以繼續回覆工單。':'說出專案名稱與工作內容，迪西會安排分工，並在右邊顯示進度。'))
  if(!d.native)hello.append(btn('帶入 DemoShop 唯讀範例',()=>{input.value='DemoShop，三項工作都只做唯讀分析。\n1. 整理訂單成立流程。\n2. 核對庫存扣減。先問我想看付款時、出貨時或兩者，收到答覆再分析。\n3. 檢查取消訂單時如何補回庫存。';input.focus()}))
  log.append(hello)
 }
 for(const m of d.messages){
  const block=item('article','',m.who==='你'?'user81':'manager81')
  block.append(item('small',m.who+'　'+new Date(m.at).toLocaleTimeString('zh-TW',{hourCycle:'h23',hour:'2-digit',minute:'2-digit'})),prose(m.text));log.append(block)
 }
 if(d.managerState==='working')log.append(item('div','●　經理處理中…','activity81'))
 if(follow)log.scrollTop=log.scrollHeight
}
function normalize(d){
 const stamp=v=>typeof v==='number'?new Date(v).toISOString():v
 for(const t of [...d.active,...d.past]){
  t.updated=stamp(t.updated)
  for(const entry of t.feed)entry.at=stamp(entry.at)
 }
 if(d.cue){
  d.cue.at=stamp(d.cue.at)
  d.cue.stage=({dispatch:'send',return:'fix',review:'check',ask:'blocked'})[d.cue.stage]||d.cue.stage
 }
 return d
}
// The bridge publishes only a small enumerated state, never the prompt or screen text.
const track843=true
let draft843=false,submitting843=0,preview843=null
// A redraw from the current terminal must confirm an edit. A Home key,
// an old prompt in scrollback, or a clear-to-cursor key alone cannot do so.
let erase844=null
const codexHint844=/^(?:Ask Codex to do anything|Explain this codebase|Summarize recent commits|(?:Improve documentation in|Find and fix a bug in|Write tests for) @filename)$/
function visibleHint844(term){
 const b=term.buffer.active,line=b.getLine(b.baseY+b.cursorY)
 const text=line?.translateToString(true)||''
 const m=/^ {0,4}[›»❯>] /u.exec(text)
 if(!m||m[0].length!==b.cursorX)return ''
 const value=text.slice(b.cursorX)
 return codexHint844.test(value)?value:''
}
function cancelErase844(){
 erase844?.listener?.dispose()
 erase844=null
}
function inputState843(data){
 if(!track843||typeof data!=='string'||!data)return
 closeReader846()
 if(terminal&&/[\r\n]/.test(data))endState846.delete(terminal.term)
 if(data==='\r'||data==='\n'){cancelErase844();draft843=false;submitting843=Date.now()+1450;return}
 if(/^(?:[\x03\x08\x0b\x15\x17\x7f]|\x1b\[3~)+$/.test(data)){
  if(draft843&&terminal&&!erase844){
   const edit={term:terminal.term,painted:false,previous:visibleHint844(terminal.term)}
   erase844=edit
   edit.listener=edit.term.onWriteParsed?.(()=>{
    if(erase844===edit){edit.painted=true;edit.listener?.dispose();edit.listener=null}
   })
  }
  return
 }
 if(!data.startsWith('\x1b')&&/[^\x00-\x1f\x7f]/u.test(data)||data.startsWith('\x1b[200~')){
  cancelErase844();draft843=true
 }
}
function emptyComposer844(term,b,cursor){
 if(erase844?.term!==term||!erase844.painted)return false
 const line=b.getLine(cursor)
 if(!line||line.isWrapped)return false
 const text=line.translateToString(true)
 const marker=/^ {0,4}[›»❯>](?= |$)/u.exec(text)
 if(!marker||b.cursorX!==marker[0].length+1)return false
 const rest=text.slice(b.cursorX)
 const next=b.getLine(cursor+1)
 if(next?.isWrapped)return false
 if(rest&&next?.translateToString(true).trim()&&!/^(?:[─━]+|(?:← for agents\s*·\s*)?\? for shortcuts)$/u.test(next.translateToString(true).trim()))return false
 if(!rest){
  // A blank first line may still precede real multiline input.
  for(let n=cursor+1;n<b.baseY+term.rows;n++){
   const below=b.getLine(n)?.translateToString(true).trim()
   if(below&&!/^(?:[─━]+|(?:← for agents\s*·\s*)?\? for shortcuts)$/u.test(below))return false
  }
  return true
 }
 // If the user typed the hint literally and pressed Home, Ctrl+U at
 // column zero must not unlock a still-visible, normally styled input.
 if(rest!==erase844.previous)erase844.previous=''
 if(codexHint844.test(rest)&&!erase844.previous)return true
 // Other native hints are dimmed. Do not treat ordinary text after the
 // cursor as empty, or inspect/publish the rest of the transcript.
 if(!/^[›»❯]$/u.test(marker[0].trim()))return false
 for(let i=b.cursorX;i<term.cols;i++){
  const cell=line.getCell(i)
  if(cell?.getChars()?.trim()&&!cell.isDim())return false
 }
 return true
}
// Only status flags cross the bridge. A line in scrollback, a bare prompt or
// a completed command is not sufficient evidence of an idle manager.
const endState846=new WeakMap()
function watchTerminal846(host){
 if(!enabled843)return
 const t=host.term
 try{
  t.parser?.registerOscHandler(7501,data=>{
   if(data==='state=working:app=codex'){endState846.set(t,'working');closeReader846()}
   else if(data==='state=done:app=codex'&&endState846.get(t)==='working')endState846.set(t,'done')
   return false
  })
 }catch{} // The completion footer also works on hosts without OSC support.
 const check=()=>{
  if(reader846?.term===t)closeReader846()
 }
 t.onResize(check)
 t.onScroll(check)
 t.buffer.onBufferChange?.(check)
 t.onWriteParsed?.(()=>{
  if(reader846?.term===t&&(!canRead846(t)||reader846.row!==t.buffer.active.baseY+t.buffer.active.cursorY))closeReader846()
 })
}
function ended846(term){
 const b=term.buffer.active, row=b.baseY+b.cursorY, line=b.getLine(row)
 if(!line||line.isWrapped||b.getLine(row+1)?.isWrapped)return false
 const text=line.translateToString(true),prompt=/^ {0,4}[›»❯>](?= |$)/u.exec(text)
 if(!prompt||b.cursorX!==prompt[0].length+1)return false
 const rest=text.slice(b.cursorX)
 if(rest&&!codexHint844.test(rest)){
  for(let i=b.cursorX;i<term.cols;i++){
   const cell=line.getCell(i)
   if(cell?.getChars()?.trim()&&!cell.isDim())return false
  }
 }
 if(endState846.has(term))return endState846.get(term)==='done'
 // Examine only the nearest non-divider line immediately above this composer.
 for(let i=row-1;i>=Math.max(0,row-6);i--){
  const s=b.getLine(i)?.translateToString(true).trim()
  if(!s||/^[─━-]+$/.test(s))continue
  return /^(?:[✻✶✳✽✢·*]\s*)?Worked for (?:<?\d+(?:\.\d+)?[hms]\s*){1,3}(?:[•·]\s*(?:done\b\s*)?(?:(?:上午|下午)\s*)?\d{1,2}:\d{2}(?:\s*[AP]M)?)?$/iu.test(s)
 }
 return false
}

// An opt-in, read-only view above the real composer. Keep xterm, its cursor,
// selections and scrollback intact. Never parse arbitrary tool output as HTML.
let reader846=null
function closeReader846(){
 if(!reader846)return
 const {view,button}=reader846
 reader846=null;view.remove()
 button.textContent='摺疊指令';button.setAttribute('aria-pressed','false')
}
function canRead846(term){
 const b=term.buffer.active
 return endState846.get(term)!=='working'&&!swap83&&terminal?.term===term&&b.viewportY===b.baseY&&screenState843()==='ready'&&
  /^\s*[›»❯>](?:\s|$)/u.test(b.getLine(b.baseY+b.cursorY)?.translateToString(true)||'')
}
function foldRows846(view,lines){
 const start=/^\s*(?:[•●⏺]\s+)?Called(?:\s|$)|^\s*[●⏺]\s+(?:Read|Edit|Write|Bash|Grep|Glob|Task|Agent|WebFetch|WebSearch|ToolSearch|PowerShell|mcp__[\w.-]+|[\w.-]+ \(MCP\))\s*\(/u
 // Keep warnings and requests visible. A normal ticket result such as
 // "無待確認事項" or "已確認" is not a request for permission.
 const alert=/\b(?:errors?|fail(?:ed|ure)?|denied|permission|approval|confirm|warning|exception|interrupt(?:ed)?)\b|錯誤|失敗|拒絕|授權|允許|警告|請.{0,6}確認|是否.{0,6}確認|(?:^|\s)[✗✘⚠]/iu
 const invocation=/^\s*(?:[•●⏺]\s*)?(?:Called\s+)?(?:[└⎿]\s*)?[\w.-]+\s*\(/u
 let n=0,plain=[]
 const flush=()=>{if(plain.length){view.append(item('div',plain.join('\n')));plain=[]}}
 for(let i=0;i<lines.length;i++){
  const line=lines[i]
  if(!start.test(line)||(alert.test(line)&&!invocation.test(line))){plain.push(line);continue}
  const block=[line]
  while(i+1<lines.length){
   const s=lines[i+1]
   const splitCall=block.length===1&&/Called\s*$/u.test(line)&&invocation.test(s)
   if(!s.trim()||start.test(s)||(!splitCall&&alert.test(s))||/^\s*(?:[•●⏺›»❯>]|Worked for\b)/u.test(s))break
   if(!/^(?:\s*[└⎿]|\s+\+\d+ lines?\b|\s{3,}(?:[{}[\]"]|[\w.-]+\(|[,.…])|\s{4,}\S)/u.test(s))break
   block.push(s);i++
  }
  const name=block.join(' ').replace(/^\s*(?:[•●⏺]\s*)?(?:Called\b\s*)?(?:[└⎿]\s*)?/u,'').match(/^[\w.-]+(?=\s*\()/)?.[0]
  if(!name){plain.push(...block);continue}
  flush()
  const group=item('details','')
  group.append(item('summary','指令　'+name.slice(0,80)+'　·　'+block.length+' 行'),item('div',block.join('\n')))
  view.append(group);n++
 }
 flush()
 return n
}
function toggleReader846(button){
 if(reader846){closeReader846();terminal?.term.focus();return}
 const term=terminal?.term, box=term?.element.querySelector('.xterm-screen')
 if(!box||!canRead846(term)){showError('請先回到終端底部，等經理回覆完成並顯示輸入提示。');return}
 const b=term.buffer.active,end=b.baseY+b.cursorY,lines=[]
 const screen=box.getBoundingClientRect(),top=shell.getBoundingClientRect().top
 const height=Math.floor(screen.top-top+screen.height*b.cursorY/term.rows)-8
 if(height<75){showError('目前沒有足夠空間顯示指令。');return}
 const first=Math.max(0,end-1000)
 for(let i=first;i<end;i++){
  const row=b.getLine(i)
  if(!row)continue
  if(row.isWrapped&&lines.length)lines[lines.length-1]+=row.translateToString(true)
  else lines.push(row.translateToString(true))
 }
 const view=item('section','','reader846')
 view.setAttribute('aria-label','終端指令閱讀模式')
 view.style.height=height+'px'
 view.tabIndex=0
 if(first)view.append(item('small','顯示最近 1,000 列。回到原文可查看更早內容。'))
 if(!foldRows846(view,lines)){showError('目前可讀取的終端紀錄內沒有可摺疊的指令。');return}
 view.onkeydown=e=>{e.stopPropagation();if(e.key==='Escape'){closeReader846();term.focus()}}
 reader846={term,view,button,row:end}
 shell.append(view);view.scrollTop=view.scrollHeight
 button.textContent='回到原文';button.setAttribute('aria-pressed','true')
}
function selected846(){
 const sel=window.getSelection()
 return reader846&&sel?.rangeCount&&reader846.view.contains(sel.anchorNode)&&reader846.view.contains(sel.focusNode)?sel.toString():''
}

function screenState843(){
 if(!embedded)return input.value.trim()?'draft':'ready'
 if(!terminal||halted||clientError||queued||pending?.keys)return 'blocked'
 if(Date.now()<submitting843)return 'working'
 const term=terminal.term,b=term.buffer.active
 const bottom=b.baseY+term.rows-1,cursor=b.baseY+b.cursorY
 const lines=[]
 // A small inline prompt can be far above the last screen row after startup or a clear.
 for(let n=b.baseY;n<=bottom;n++){
  if(n<bottom-11&&(n<cursor-5||n>cursor+4))continue
  const text=b.getLine(n)?.translateToString(true)
  if(text)lines.push(text)
 }
 const footer=lines.slice(-7).join('\n')
 if(/(esc\s+to\s+interrupt|press esc to cancel|ctrl\+c to interrupt|按\s*esc\s*中斷)/i.test(footer))return 'working'
 if(/(esc to (deny|cancel)|enter to (confirm|select)|would you like to (run|proceed|allow)|do you want to proceed|allow (once|always)|是否允許|需要你的許可)/i.test(footer))return 'permission'
 const prompt=lines.reverse().find(x=>/^\s*[›»❯>]($|\s)/u.test(x))
 if(draft843&&emptyComposer844(term,b,cursor)){draft843=false;cancelErase844()}
 if(draft843)return 'draft'
 return prompt?'ready':'quiet'
}
function pollArgs843(){
 if(!track843)return {}
 const screen843=screenState843()
 const done=embedded&&screen843==='ready'&&!swap83&&ended846(terminal.term)
 if(reader846&&(!canRead846(reader846.term)||gone))closeReader846()
 return {screen843,ended846:done,page843:page,hold843:!!document.querySelector('dialog[open]')||!!swap83,preview843:!!preview843}
}
function renderState843(m){
 if(!track843||!m)return
 if(preview843&&modal82.open&&!saving82)preview843(m)
 if(!embedded||clientError||halted||swap83)return
 const node=$('#connection'),count=cache?.inboxCount||0
 const inbox=count?'待讀 '+count+'　':''
 const hint=count?(m.delivery843==='manual'?'請說「讀取看板」':m.delivery843==='sent'?'已提醒經理':'等候自動讀取'):''
 const stale=m.busyReason843==='經理狀態待同步'
 const age=m.lastPreview>0?Math.max(0,Math.floor((m.at-m.lastPreview)/1000)):null
 const state=m.busyReason843||hint||(m.busy?'經理處理中':'經理閒置')
 const side=[cache?.ask?'待你回答 '+cache.ask:'',cache?.qa?'審查 '+cache.qa:''].filter(Boolean)
 const label=inbox+state+(stale&&age!==null?' · 距更新 '+age+' 秒':side.length?' · '+side.join(' · '):'')
 node.dataset.phase=stale?'sync':m.busy||count?'busy':'idle'
 if(node.textContent!==label)node.textContent=label
 node.classList.toggle('pending814',!!count)
 node.style.cssText='max-width:50%;overflow:hidden;text-overflow:ellipsis;display:block;white-space:nowrap'
 node.title=[label,m.activityPreview,age!==null?'最近紀錄距今 '+age+' 秒':'',m.inbox843,hint].filter(Boolean).join(' · ')
}
async function poll(){
 if(gone)return
 try{
  const d=await api({op:'ping',version:ver,...pollArgs843()})
  if(d.relay)sync83(d.relay)
  if(d.meter)renderMeter82(d.meter)
  if(d.updates)status84(d.updates)
  if(!d.same){
   if(cache&&d.desktopNotice?.id&&cache.desktopNotice?.id!==d.desktopNotice.id)flash82(d.desktopNotice.text)
   cache=normalize(d);ver=d.version
   window.PM81.space831?.dispatch(d.visits)
   if(gone)return
   if(embedded)showNotice(d);else renderChat(d)
   send({type:'state',data:d})
   if(embedded&&!clientError)$('#connection').textContent=halted?'已結束':'互動終端'
  }
  renderState843(d.meter)
 }catch(e){if(preview843)preview843({busy:true,busyReason843:'正在重新連線'});if(!gone&&!(embedded&&halted))send({type:'problem',message:'與本機經理失去連線，請檢查 PowerShell 視窗。'})}
 finally{if(!gone)setTimeout(poll,900)}
}
const ref=t=>({id:t.id,key:t.key,rev:t.rev})
async function info(txt,sections){
 const d=$('#prompt81')
 const node=d.querySelector('pre')
 node.classList.remove('reader843')
 if(Array.isArray(sections)){
  node.replaceChildren()
  for(const [title,raw] of sections){
   const value=item('div',raw)
   readable843(value)
   node.append(item('h4',title),value)
  }
 }else{
  node.textContent=txt
  readable843(node)
 }
 if(!d.open)d.showModal()
}
// Review targets are identified by immutable references, never by the printed card number.
function cross844(){
 const all=cache.past.filter(t=>['review','done'].includes(t.state)&&!t.archived&&t.role!==3&&!t.reviewOf&&!t.clearing&&t.check!=='running')
 const groups=new Map(),chosen=new Set()
 for(const t of all){
  const key=JSON.stringify([t.project,t.scope||''])
  if(!groups.has(key))groups.set(key,[])
  groups.get(key).push(t)
 }
 const eligible=[...groups.values()].filter(g=>g.length>=2)
 const {body,ok}=dialog834('交叉驗收','開始唯讀審查',false,async()=>{
  const targets=deck.filter(t=>chosen.has(t.ref))
  const text=memo.value.trim()
  if(targets.length<2||targets.length>8||!text||text.length>900)throw Error('請選 2 至 8 張工單並核對重點。')
  if(targets.some(t=>!cache.past.some(v=>v.ref===t.ref&&v.key===t.key&&v.rev===t.rev)))throw Error('工單已有變動，請關閉後重新選擇。')
  return (await api({op:'cross',targets:targets.map(ref),focus:text})).message
 })
 body.className='pmReview844'
 ok.disabled=true
 if(!eligible.length){
  body.append(item('p','請先準備同一專案、同一範圍的兩張待驗收或已完成原工單。已封存、審查中和 QA 卡不列入。','dim82'))
  settings834.showModal();return
 }
 let deck=eligible.find(g=>g.includes(selected()))||eligible[0]
 const head=item('div','','pmScope844'),scope=item('select'),total=item('b')
 scope.setAttribute('aria-label','專案及範圍')
 eligible.forEach((g,i)=>{
  const opt=item('option',g[0].project+'　/　'+(g[0].scope||'根目錄'))
  opt.value=i;opt.selected=g===deck;scope.append(opt)
 })
 head.append(scope,total)
 const cards=item('div','','pmList844'),memo=item('textarea','','note82'),chips=item('div','','pmChips844')
 memo.setAttribute('aria-label','審查重點');memo.maxLength=900;memo.rows=2;memo.placeholder='選用下方範例，或直接寫下要核對的問題。'
 const presets=[['核對證據','只核對回報與證據是否一致，不擴大範圍。'],['對照需求','逐項比對原需求，指出缺漏並列出對應票號。'],['找出矛盾','只找出各份回報之間互相矛盾的結論。']]
 memo.value=presets[0][1]
 const refresh=()=>{
  total.textContent='已選 '+chosen.size+' / 8'
  ok.disabled=busy834||chosen.size<2||!memo.value.trim()
  ok.textContent=chosen.size>=2?'送交拉拉審查 · '+chosen.size+' 張':'請至少選 2 張'
  for(const c of cards.querySelectorAll('input'))c.disabled=!c.checked&&chosen.size>=8
  Array.from(chips.children).forEach((b,i)=>b.setAttribute('aria-pressed',memo.value===presets[i][1]))
 }
 for(const [label,s] of presets)chips.append(action82(label,()=>{memo.value=s;refresh()}))
 memo.oninput=refresh
 function draw(){
  chosen.clear();cards.replaceChildren()
  for(const t of deck){
   const row=item('label'),box=item('input'),id=item('code',code845(t)),title=item('span',t.title),label=item('small',t.state==='done'?'已完成':'待驗收')
   box.type='checkbox';box.onchange=()=>{if(box.checked)chosen.add(t.ref);else chosen.delete(t.ref);refresh()}
   row.append(box,id,title,label);row.title=t.code+' · '+t.title;cards.append(row)
  }
  refresh()
 }
 scope.onchange=()=>{deck=eligible[Number(scope.value)];draw()}
 body.append(head,cards,item('strong','審查重點'),chips,memo,item('p','拉拉會以唯讀方式交叉核對原票。新開審查對話會使用額度。','dim82'))
 draw();settings834.showModal();scope.focus()
}
function clickBox844(label,change,host){
 const line=item('label','','pmAgree844'),box=item('input')
 box.type='checkbox';box.checked=false;box.onchange=change
 line.append(box,item('span',label));host.append(line);return box
}
function cleanupConsent844(t,p,host,change){
 const extra=[]
 if(t.state==='ask')extra.push(clickBox844('取消 '+code845(t)+' 的待答問題，不代為回答',change,host))
 if(p.localOnly)extra.push(clickBox844('已核對 '+code845(t)+' 的帳號與路徑，只清理本機卡片和列出的文件',change,host))
 return extra
}
function approval844(t,p,op){
 return {accepted:true,action:op,ref:t.ref,cancelAsk:t.state==='ask',localOnly:!!p?.localOnly,files:p?.files?.length||0}
}
function quickRemove844(t,op){
 const drop=op==='drop'
 if(!drop&&(!enabled843||!t.recycleOK))throw Error('請先完成工單，並關閉該對話。')
 const name=drop?'只移卡':'刪對話與卡'
 const {body,ok}=dialog834(name,drop?'移除這張卡':'確認移除對話和卡',true,async()=>{
  if(!live847(t))throw Error('工單已變動，請取消並重開。')
  if(!agree.checked)throw Error('請先確認清理範圍。')
  const req=drop?{op,...ref(t),confirm:t.id}:{op,...ref(t),confirm:t.thread,closed:true,approval844:approval844(t,null,op)}
  const r=await api(req);return r.message
 })
 ok.disabled=true
 const notice=drop?'只移除此卡。原對話、派工文件及專案均保留。':(cache.vendor==='codex'?'永久刪除 Codex 原對話與卡片，無法復原。':'Claude 本機紀錄將移入回收區，永久移除卡片，雲端對話保留。')+'保留派工文件與專案。'
 body.className='preview834'
 body.append(item('strong',code845(t)+'　'+t.project+'　'+t.title),item('code',t.thread||''),item('p',notice,'warning834'))
 const agree=clickBox844(drop?'已核對卡號，只移除此卡':'已關閉原對話並核對移除範圍',()=>{ok.disabled=!agree.checked},body)
 settings834.showModal()
}

async function run(op,card846){
 const t=arguments.length>1?card846:selected(),key=t?ref(t):{}
 if(op==='round'){
  const round=cache.round
  const empty=enabled843&&cache.active.length===0&&cache.past.length===0&&!cache.pastTotal
  if(!await choose845('結束第 '+round+' 輪？',empty?'目前看板已清空。新一輪的預設票號會從 TASK-001、QA-001 開始。':'已完成、封存及審查紀錄都會保留，編號繼續累計。','開始新一輪'))return
  await api({op,confirm:round})
 }else if(op==='brief'){await info((await api({op,view:'today'})).text)}
 else if(op==='budget'||op==='width'){
  const value=op==='budget'?
   await choose845('用量預警','輸入本輪工單的 Token 數量。設為 0 即可關閉提醒。','儲存預警',{input:'number',value:cache.bill.budget,presets:[[0,'關閉'],[50000,'5 萬'],[100000,'10 萬'],[200000,'20 萬']]}):
   await choose845('終端看板寬度','下次以 -Classic 或 -Tab 啟動終端雙欄時套用。圖形看板可直接拖曳分隔線。','儲存寬度',{choices:[27,32,35,40].map(w=>[w,w+' %']),value:cache.width})
  if(value!==null)flash82((await api({op,value:op==='width'?Number(value):value})).message)
 }else if(op==='cross'){
  return cross844()
 }else if(op==='forget'){
  const {entries}=await api({op:'memories'})
  if(!entries.length)return info('目前沒有專案記憶。')
  const pick=await choose845('管理記憶','選擇要移除的專案記憶。','下一步',{choices:entries.map((r,i)=>[String(i),r.project+' · '+r.text])})
  if(pick===null)return
  const m=entries[Number(pick)]
  if(m&&await choose845('移除專案記憶？',m.project+' · '+m.text,'確認移除',{danger:true}))flash82((await api({op,id:m.id,rev:m.rev,confirm:m.id})).message)
 }else if(op==='paths'){return info('專案根目錄　'+cache.root+'\n經理　'+cache.manager+'\n任務　'+cache.tasks+'\n專案　'+(t?.project||'未選取工單')+'\n範圍　'+(t?.scope||'根目錄'))}
 else if(!t)throw Error('請先選擇一張卡片。')
 else if(['read','detail'].includes(op)){
  const d=await api({op,...key});return info(d.items.map(x=>x.join('\n')).join('\n\n'),d.items)
 }else if(op==='resumeText'){
  if(!t.resumeOK)throw Error('尚未取得可接續的對話。')
  return info((cache.vendor==='codex'?'codex resume ':'claude --resume ')+t.thread+'\n\n請先核對專案目錄，接續前確認經理未在處理這張票。')
 }else if(op==='export'){
  const kind=await choose845('匯出文件',code845(t)+'　'+t.title,'匯出',{choices:[['reader','閱讀版'],['jira','Jira 工單'],['pr','PR 說明'],['changes','變更摘要'],['tests','測試紀錄']]})
  if(kind)await info((await api({op,...key,kind})).message)
 }else if(op==='drop'||op==='recycle'){
  return quickRemove844(t,op)
 }else{const out=await api({op,...key});if(out.message)flash82(out.message)}
 ver=-1
}
async function mini(on){
 if(desktop){window.chrome.webview.postMessage(on?'pm813:mini':'pm813:restore');return}
 if(!on){document.body.classList.remove('sim71');pip?.close();send({type:'mini',value:false});return}
 send({type:'mini',value:true})
 if(window.documentPictureInPicture){
  try{
   pip=await documentPictureInPicture.requestWindow({width:462,height:370})
   const w=pip,doc=w.document
   doc.title='Pixel Manager 8.4.7'
   doc.body.style.cssText='margin:0;background:#0c151f;color:#e7f1ff;font:15px system-ui;text-align:center'
   const cv=doc.createElement('canvas'),ctx=cv.getContext('2d'),badge=doc.createElement('p'),back=doc.createElement('button')
   cv.style.cssText='display:block;width:100%;height:calc(100vh - 96px);object-fit:contain'
   back.textContent='還原看板';back.onclick=()=>w.close()
   doc.body.append(cv,badge,back)
   const frame=()=>{
    const src=retro847?canvas847:$('#stage canvas')
    if(src&&src.width&&src.height){
     if(cv.width!==src.width||cv.height!==src.height){cv.width=src.width;cv.height=src.height}
     ctx.drawImage(src,0,0)
    }
    badge.textContent='執行中 '+(cache?.work||0)+'　待確認 '+(cache?.ask||0)+'　審查 '+(cache?.qa||0)
   }
   const id=w.setInterval(frame,180)
   w.addEventListener('pagehide',()=>{w.clearInterval(id);pip=null;document.body.classList.remove('sim71');send({type:'mini',value:false})},{once:true})
   return
  }catch{}
 }
 document.body.classList.add('sim71')
}
window.PM81={
 left:factory=>embedded?mountTerminal(factory):({term:{focus:()=>input.focus()},dims:()=>({})}),
 addEventListener(type,fn){listener=fn},
 async postMessage(m){
  if(typeof m==='string'){if(m==='pm71:restore')document.body.classList.remove('sim71');return mini(m==='pm71:mini')}
  if(m.type==='ready'){
   if(desktop)requestAnimationFrame(()=>requestAnimationFrame(()=>{
    if(!embedded||($('#shell .xterm')&&terminal))window.chrome.webview.postMessage('pm813:ready')
   }))
   if(embedded){setSize(m);terminal.term.focus();kick()}else input.focus()
   return poll()
  }
  if(embedded&&side83&&m.name===side83.name){
   if(m.type==='input')type83(side83,encode.encode(m.data))
   return
  }
  if(embedded&&m.name===mainName83){
   if(m.type==='resize')setSize(m)
   else if(m.type==='input'){inputState843(m.data);enqueue(encode.encode(m.data))}
   return
  }
  if(m.type!=='call')return
  const record843=['detail','read','docs'].includes(m.op)&&$('#loading')
  const card846=record843&&matchCard846(m)
  try{
   const data=await api(m)
   if(m.op==='catalog'&&enabled843)catalogPreview=data
   if(record843?.isConnected&&Array.isArray(data.items)){
    if(m.op!=='detail')history843.set(record843,data.items)
    if(card846)detail846.set(record843,card846)
   }
   if(m.op==='trail')for(const x of data.rows)x.at=new Date(x.at).toISOString()
   send({type:'result',req:m.req,data});ver=-1
  }catch(e){send({type:'result',req:m.req,error:e.message})}
 }
}
$('#prompt81 button').onclick=()=>$('#prompt81').close()

// Shared dashboard + transfer UI. The TUI keeps its native key map.
let hold82=false,meter82={},dismiss82='',timer82=0
const dash82=item('section','','dash82'),tip82=item('div','','tip82'),modal82=item('dialog','','handoff82')
const icon82=(path)=>'<svg width="17" height="17" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="'+path+'"/></svg>'
const handIcon82=icon82('M3 7h17l-4-4m5 14H4l4 4M4 17l4-4m12-6-4 4')
dash82.innerHTML='<div class="meta82"><span class="modelIcon82">'+icon82('m12 2 9 5v10l-9 5-9-5V7z M3 7l9 5 9-5m-9 5v10')+'</span><strong>—</strong><span class="eff82" role="status" aria-atomic="true">推理 讀取中</span><span class="grow"></span><button class="launch82" title="預覽或交接經理對話">'+handIcon82+'交接</button><button class="past82" aria-label="交接紀錄" title="交接紀錄">'+icon82('M3 11a9 9 0 1 1 2 7M3 5v6h6m3-4v5l3 2')+'</button></div><div class="meters82"></div>'
// Ticket reports are untrusted. Use only text nodes and a small fixed set of
// elements. No HTML, URL resolution, network loads or executable attributes.
const history843=new WeakMap()
// Bind the exact ticket that supplied this detail. Neither its label nor its
// position is unique across history, and the highlighted ticket can change while a request is outstanding.
const detail846=new WeakMap()
function matchCard846(key){
 if(!cache||!key?.id||!key.key||key.rev==null)return
 const rows=[...cache.active,...cache.past].filter(t=>t.id===key.id&&t.key===key.key&&t.rev===key.rev)
 if(rows.length===1)return rows[0]
}
// Every action is bound to the ticket that was displayed, never its ordinal.
let graph847=null, flight847=false
function selected(){return graph847?.selected()}
function commands847(t){
 if(!t)return []
 const a=[]
 const add=(op,label,key='',danger=false)=>a.push({op,label,key,danger})
 add('detail','完整詳情','Enter')
 add('read','工作紀錄')
 if(!t.clearing){
  if(t.canReply||t.resend)add('reply',t.resend?'重送回覆':'回覆經理','R')
  if(t.resumeOK){
   add('desktop',cache.vendor==='antigravity'?'終端續談':'桌面開啟','O')
   add('resumeText','續談指令')
  }
  add('export','匯出文件')
  add('paths','工單路徑','D')
  if(enabled843&&t.purgeOK)add('inspect','核對原對話')
  if(['done','cancelled'].includes(t.state)&&t.check!=='running'){
   add('archive',t.archived?'還原':'封存','A')
   if(t.desktopState847!=='sending')add('drop','只移卡','Del',true)
  }
 }
 if(enabled843&&t.recycleOK)add('recycle','刪對話與卡','X',true)
 if(enabled843&&t.purgeOK)add('purge',t.clearing?'接續清理':'刪對話、卡與文件','',true)
 return a
}
function live847(t){
 const x=t&&matchCard846(t)
 return x&&x.ref===t.ref&&x.thread===t.thread?x:null
}
async function perform847(t,op){
 if(flight847||busy834||gone)return
 const x=live847(t)
 if(!x||!commands847(x).some(a=>a.op===op)){
  flash82(x?'這張工單目前無法執行此操作。':'工單已更新，請重新選取。')
  return
 }
 flight847=true
 try{
  $('#right').focus({preventScroll:true})
  if(op==='reply')return await graph847.reply(x)
  if(op==='detail')return await graph847.detail(x)
  if(op==='inspect')return await cleanupDialog843(x)
  if(op==='purge')return await purge834(x)
  await run(op,x)
 }catch(e){flash82(e.message)}
 finally{flight847=false}
}
function cardTools846(modal,t){
 if(!t||modal.querySelector('.cardTools846'))return
 const row=item('section','','cardTools846'),more=item('details','','remove846'),danger=item('div')
 row.setAttribute('aria-label','工單操作')
 more.append(item('summary','清理選項'),danger)
 for(const a of commands847(t)){
  if(['detail','read','reply'].includes(a.op))continue
  const b=action82(a.label,()=>{
   if(!live847(t)){row.replaceChildren(item('small','工單已更新，請關閉後重新開啟詳情。'));return}
   $('#modal').close()
   perform847(t,a.op)
  })
  b.dataset.cardAction=a.op
  if(a.key)b.title=a.label+'（看板按 '+a.key+'）'
  ;(a.danger?danger:row).append(b)
 }
 if(danger.childElementCount)row.append(more)
 if(row.childElementCount)modal.prepend(row)
}
const pop847=item('dialog','','pop847')
pop847.setAttribute('aria-label','工單操作')
document.body.append(pop847)
function closePop847(){
 pop847.close()
 $('#right').focus({preventScroll:true})
}
pop847.addEventListener('click',e=>{if(e.target===pop847)closePop847()})
pop847.addEventListener('cancel',e=>{e.preventDefault();closePop847()})
pop847.addEventListener('keydown',e=>{
 e.stopPropagation()
 const group=[...pop847.querySelectorAll('button')],i=group.indexOf(document.activeElement)
 if(['ArrowUp','ArrowDown','Home','End'].includes(e.key)){
  e.preventDefault()
  group[e.key==='Home'?0:e.key==='End'?group.length-1:(i+(e.key==='ArrowDown'?1:-1)+group.length)%group.length].focus()
 }
})
function context847(t,x,y){
 if(!live847(t)||!graph847?.list()||$('dialog[open]')||flight847)return
 const wrap=item('div'),head=item('div','','popTitle847')
 head.append(item('b',code845(t)),item('span',t.title))
 wrap.append(head)
 let danger=false
 for(const a of commands847(t)){
  const b=action82(a.label,()=>{closePop847();perform847(t,a.op)})
  b.dataset.popAction=a.op
  if(a.danger){b.classList.add('danger847');if(!danger)b.classList.add('first847');danger=true}
  if(a.key)b.append(item('kbd',a.key))
  wrap.append(b)
 }
 $('#right').focus({preventScroll:true})
 graph847.select(t)
 pop847.replaceChildren(wrap)
 pop847.showModal()
 const rect=pop847.getBoundingClientRect()
 pop847.style.left=Math.max(8,Math.min(innerWidth-rect.width-8,x))+'px'
 pop847.style.top=Math.max(8,Math.min(innerHeight-rect.height-8,y))+'px'
 pop847.scrollTop=0
}
for(const evt of ['contextmenu','click']){
 $('#list').addEventListener(evt,e=>{
  const b=e.target.closest('[data-more847]'),row=e.target.closest('[data-card]')
  if(!row||evt==='click'&&!b||evt==='contextmenu'&&e.shiftKey)return
  e.preventDefault();e.stopImmediatePropagation()
  const box=(b||row).getBoundingClientRect()
  context847(graph847?.row(Number(row.dataset.card)),e.clientX||box.right-10,e.clientY||box.bottom)
 },true)
}
window.addEventListener('resize',()=>{if(pop847.open)closePop847()})
// Shortcuts never run on the left console, editors, dialogs or a stale selection.
document.addEventListener('keydown',e=>{
 if(e.ctrlKey||e.metaKey||e.altKey||e.isComposing||gone||!cache||$('dialog[open]')||!graph847?.list())return
 if(!$('#right').contains(e.target)||e.target.closest('input,select,textarea,[contenteditable=true],button')||$('main').classList.contains('solo'))return
 if(e.shiftKey&&e.key!=='F10')return
 const k=e.key.toLowerCase(),op=({o:'desktop',a:'archive',d:'paths',delete:'drop',x:'recycle',n:'round',v:'style',z:'quality',contextmenu:'context',f10:e.shiftKey?'context':''})[k]
 if(!op)return
 e.preventDefault();e.stopImmediatePropagation()
 if(e.repeat||flight847||busy834)return
 if(op==='round'){run('round').catch(err=>flash82(err.message));return}
 if(op==='style'){cycle847();return}
 if(op==='quality'){quality847();return}
 const t=selected()
 if(op==='paths'){run('paths',t).catch(err=>flash82(err.message));return}
 if(!t){flash82('請先用方向鍵選取一張工單。');return}
 if(op==='context'){
  const box=$('#list .ticket.selected')?.getBoundingClientRect()
  if(box)context847(t,box.left+24,box.top+28)
  return
 }
 perform847(t,op)
},true)


// Retro uses the same 80 × 24 cells and 12 frames as the terminal renderer.
// It is a presentation choice, with no second task list or independent selection.
let frames847,loading847,retro847=false,step847=0,tick847,hd847=false
const style847=$('#retro847'),canvas847=item('canvas','','cells847')
canvas847.width=80;canvas847.height=24;canvas847.hidden=true
canvas847.setAttribute('aria-label','復古辦公室')
$('#stage').after(canvas847)
function draw847(){
 if(!retro847||!cache||!frames847)return
 let scene=cache.qa?'review':cache.work?'work':meter82.busy?'dispatch':'idle'
 const c=cache.cue,stage=({send:'dispatch',check:'review',blocked:'ask',fix:'return'})[c?.stage]||c?.stage
 if(c&&Date.now()-(Number(c.at)||Date.parse(c.at))<3800&&['dispatch','return','pass','review','work','ask'].includes(stage))scene=stage
 if(cache.ask)scene='ask'
 if(cache.collisions?.length)scene='conflict'
 const s=frames847[scene][step847++%12],ctx=canvas847.getContext('2d'),data=ctx.createImageData(80,24)
 for(let i=0,k=0;i<s.length;i+=6){
  const color=parseInt(s.slice(i,i+6),16)
  data.data[k++]=color>>16;data.data[k++]=color>>8&255;data.data[k++]=color&255;data.data[k++]=255
 }
 ctx.putImageData(data,0,0)
 canvas847.dataset.scene=scene
}
function leave847(){
 retro847=false;clearInterval(tick847)
 style847.classList.remove('active');style847.setAttribute('aria-pressed','false')
 $('#right').classList.remove('showRetro847')
 canvas847.hidden=true
 graph847?.pause()
}
async function enter847(){
 if(retro847||loading847||!cache)return
 loading847=true;style847.disabled=true
 try{
  if(!frames847){
   const {frames}=await api({op:'retro847'})
   for(const k of ['idle','dispatch','work','ask','review','return','pass','conflict']){
    const arr=frames?.[k]
    if(!Array.isArray(arr)||arr.length!==12||!arr.every(s=>typeof s==='string'&&s.length===11520&&/^[0-9a-f]+$/.test(s)))throw Error('缺少復古畫格，請核對安裝檔。')
   }
   frames847=frames
  }
  if(gone)return
  if($('#cast').hidden)$('#fold').click()
  retro847=true
  $('#right').classList.add('showRetro847')
  style847.classList.add('active');style847.setAttribute('aria-pressed','true')
  for(const b of document.querySelectorAll('[data-style]'))b.setAttribute('aria-pressed','false')
  canvas847.hidden=false
  graph847.pause()
  draw847()
  tick847=setInterval(()=>{if(!document.hidden&&!graph847.stopped())draw847()},455)
 }catch(e){leave847();flash82(e.message)}
 finally{style847.disabled=false;loading847=false}
}
style847.onclick=()=>{if(retro847)$('#styles [data-style].active')?.click();else enter847()}
$('#styles').addEventListener('click',e=>{
 if(e.target.closest('[data-style]')&&retro847)leave847()
},true)
$('#people').addEventListener('click',()=>{if(retro847)$('#styles [data-style].active')?.click()},true)
function cycle847(){
 if(loading847)return
 const list=[...document.querySelectorAll('#styles button:not(:disabled)')]
 if($('#cast').hidden){$('#fold').click();list[0]?.click();return}
 if(retro847){$('#fold').click();return}
 const index=list.findIndex(b=>b.classList.contains('active'))
 list[index+1]?.click()
}
function quality847(){
 if(retro847){$('#styles [data-style].active')?.click()}
 hd847=!hd847
 try{localStorage.setItem('pm847-hd',hd847?'1':'0')}catch{}
 graph847?.redraw()
 flash82(hd847?'HD 已開啟，使用較高的繪製解析度。':'已恢復自動畫質。')
}
try{hd847=localStorage.getItem('pm847-hd')==='1'}catch{}
window.PM81.scale847=normal=>hd847?Math.min(2.5,normal*1.5):normal
window.PM81.retroOn847=()=>retro847
window.PM81.bind847=hooks=>{graph847=hooks}


function plain843(source){
 return source.trim().replace(/\n(?:[ \t]*\n)+/g,'\n').replace(/^ {0,3}#{1,6}[ \t]+/gm,'').replace(/\*\*([^*\n]+)\*\*|`([^`\n]+)`/g,(_,a,b)=>a||b)
}
function markdown843(source){
 const root=item('div','','md843')
 const lines=source.replace(/\r\n?/g,'\n').split('\n')
 const plain=()=>item('div',source,'raw843')
 if(source.length>240000||lines.length>3500)return plain()
 let budget=6400
 const node=(tag,s='',cls='')=>{
  if(--budget<0)throw new RangeError('Long report')
  return item(tag,s,cls)
 }
 function inline(el,s){
  let ptr=0
  for(const m of s.matchAll(/`([^`\n]+)`|\*\*([^*\n]+)\*\*/g)){
   if(m.index>ptr)el.append(s.slice(ptr,m.index))
   el.append(m[1]?node('code',m[1]):node('strong',m[2]))
   ptr=m.index+m[0].length
  }
  el.append(s.slice(ptr));return el
 }
 const cells=s=>s.trim().replace(/^\||\|$/g,'').split(/(?<!\\)\|/).map(x=>x.trim().replace(/\\\|/g,'|'))
 const tableStart=i=>lines[i]?.includes('|')&&lines[i+1]?.includes('|')&&cells(lines[i+1]).every(x=>/^:?-{3,}:?$/.test(x))&&cells(lines[i]).length===cells(lines[i+1]).length
 const bullet=/^\s*([-+*]|\d{1,7}[.)])\s+(.+)$/
 try{
  for(let i=0;i<lines.length;){
   const s=lines[i]
   if(!s.trim()){i++;continue}
   const fence=/^ {0,3}(`{3,}|~{3,})(.*)$/.exec(s)
   if(fence){
    const begin=++i
    while(i<lines.length&&!(lines[i].trim().startsWith(fence[1])&&/^(?:`+|~+)$/.test(lines[i].trim())))i++
    const code=lines.slice(begin,i++).join('\n')
    const group=node('div','','code843'),head=node('div'),pre=node('pre',code),copy=node('button','複製程式碼')
    copy.type='button'
    copy.onclick=async ev=>{
     ev.stopPropagation()
     try{await navigator.clipboard.writeText(code);copy.textContent='已複製'}
     catch{const r=document.createRange();r.selectNodeContents(pre);const sel=getSelection();sel.removeAllRanges();sel.addRange(r);copy.textContent='已選取，請按 Ctrl+C'}
     setTimeout(()=>copy.textContent='複製程式碼',2400)
    }
    head.append(node('small',fence[2].trim().slice(0,48)||'程式碼'),copy)
    group.append(head,pre);root.append(group)
   }else if(tableStart(i)){
    const wrap=node('div','','table843'),table=node('table'),head=node('thead'),body=node('tbody')
    const formats=cells(lines[i+1])
    const row=(parent,values,tag)=>{
     const tr=node('tr')
     values.forEach((v,k)=>{
      const cell=inline(node(tag),v),fmt=formats[k]||''
      if(fmt.endsWith(':'))cell.style.textAlign=fmt.startsWith(':')?'center':'right'
      tr.append(cell)
     })
     parent.append(tr)
    }
    row(head,cells(s),'th')
    i+=2
    while(i<lines.length&&lines[i].includes('|')&&!tableStart(i))row(body,cells(lines[i++]),'td')
    table.append(head,body);wrap.append(table);root.append(wrap)
   }else if(bullet.test(s)){
    const numbered=/^\s*\d/.test(s),list=node(numbered?'ol':'ul')
    let m
    while(i<lines.length&&(m=bullet.exec(lines[i]))&&numbered===/^\d/.test(m[1])){
     const li=inline(node('li'),m[2])
     if(numbered)li.value=parseInt(m[1],10)
     list.append(li);i++
    }
    root.append(list)
   }else{
    const h=/^ {0,3}(#{1,6})\s+(.+)$/.exec(s)
    if(h)root.append(inline(node(h[1].length===1?'h3':'h4'),h[2]))
    else if(/^\s*>/.test(s))root.append(inline(node('blockquote'),s.replace(/^\s*>\s?/,'')))
    else if(/^\s*(?:-{3,}|\*{3,}|_{3,})\s*$/.test(s))root.append(node('hr'))
    else root.append(inline(node('div','','mdline843'),s))
    i++
   }
  }
 }catch(err){if(err instanceof RangeError)return plain();throw err}
 return root
}
function readable843(el,source=el.textContent,always=false){
 if(!enabled843||!source||source.length>240000||!always&&!/(?:^|\n)[ \t]*(?:#{1,6}\s|>[ \t]|[-+*]\s|\d+[.)]\s|~~~)|\*\*|`|\|[- :]+\|/.test(source))return
 const formatted=markdown843(source)
 if(!formatted.classList.contains('md843'))return
 const toggle=item('button','原文','rawToggle843')
 toggle.type='button';toggle.setAttribute('aria-pressed','false')
 const original=item('div',source,'raw843');original.hidden=true
 toggle.onclick=e=>{
  e.stopPropagation()
  original.hidden=!original.hidden;formatted.hidden=!original.hidden
  toggle.textContent=original.hidden?'原文':'排版'
  toggle.setAttribute('aria-pressed',String(!original.hidden))
 }
 el.classList.add('reader843')
 el.replaceChildren(toggle,formatted,original)
}
function enhanceBoard843(){
 const modal=$('#modal .content'),list=$('#list')
 // The bundled viewer splits history on empty lines. Restore each source
 // before formatting so tables, code fences and blank lines stay intact.
 new MutationObserver(records=>{
  if(!modal.querySelector('#reader,#moreinfo,#answer,#respond'))return
  for(const rec of records)for(const n of rec.removedNodes){
   cardTools846(modal,detail846.get(n))
   const items=history843.get(n)
   if(!items||!modal.querySelector('#moreinfo'))continue
   const actions=modal.querySelector(':scope > .actions')
   if(!actions)continue
   modal.querySelectorAll(':scope > h4,:scope > .item').forEach(el=>el.remove())
   for(const [title,raw] of items)actions.before(item('h4',title),item('div',raw,'item'))
  }
  for(const el of modal.querySelectorAll('.item:not(.reader843)'))readable843(el)
 }).observe(modal,{childList:true})
 new MutationObserver(()=>{
  for(const el of modal82.querySelectorAll('.brief82'))if(el.childElementCount===0)readable843(el)
 }).observe(modal82,{childList:true,subtree:true})
 const room=$('#workroom')
 new MutationObserver(()=>{
  for(const el of room.querySelectorAll('.workrow p:not(.reader843),.workrow .askbox:not(.reader843)')){
   if(!el.childElementCount&&!el.closest('.watchlist'))readable843(el)
  }
 }).observe(room,{childList:true,subtree:true})
 const expanded=new Set()
 function fit(){
  for(const el of list.querySelectorAll('.ticket.ask:not(.expanded843) .desc')){
   const more=el.closest('.ticket').querySelector('.more843')
   if(more)more.hidden=el.scrollHeight<=el.clientHeight+1
  }
 }
 const resize=new ResizeObserver(fit);resize.observe(list)
 new MutationObserver(()=>{
  const valid=new Set()
  for(const label of list.querySelectorAll('.desk847'))label.title=label.textContent
  for(const desc of list.querySelectorAll('.ticket .desc')){
   const raw=desc.textContent,card=desc.closest('.ticket'),reply=card.querySelector('[data-answer]')
   if(!reply){desc.textContent=plain843(raw);continue}
   const k=JSON.stringify([card.querySelector('.code').textContent,card.querySelector('.project').textContent,raw])
   valid.add(k)
   const more=item('button','','more843'),actions=item('div','','askActions843')
   more.type='button';reply.before(actions);actions.append(reply,more)
   function draw(){
    const open=expanded.has(k)
    card.classList.toggle('expanded843',open);more.textContent=open?'收合':'展開全文'
    more.setAttribute('aria-expanded',String(open))
    desc.classList.remove('reader843')
    desc.textContent=open?raw:plain843(raw)
    if(open)readable843(desc,raw,true)
   }
   more.onkeydown=event=>{
    if(event.key.toLowerCase()==='r'&&!event.altKey&&!event.ctrlKey&&!event.metaKey&&!event.isComposing){
     event.stopPropagation();event.preventDefault();if(!event.repeat)reply.click()
    }
   }
   more.onclick=event=>{
    event.preventDefault();event.stopPropagation()
    if(expanded.has(k))expanded.delete(k);else expanded.add(k)
    draw()
    if(!expanded.has(k)&&card.getBoundingClientRect().top<list.getBoundingClientRect().top)card.scrollIntoView({block:'nearest'})
   }
   draw()
  }
  for(const key of expanded)if(!valid.has(key))expanded.delete(key)
  fit()
 }).observe(list,{childList:true})
}
enhanceBoard843()

const gauges82=[['context','上下文','#63dec2'],['short','5 小時','#79b8ff'],['week','7 天','#b099fc'],['ram','系統 RAM','#e8b574']].map(([key,label,color])=>{
 const el=item('div','','meter82')
 el.style.setProperty('--ink',color)
 el.innerHTML='<div><span>'+label+'</span><b>—</b></div><div class="track82"><i></i></div>'
 dash82.querySelector('.meters82').append(el)
 return {el,key,label}
})
tip82.hidden=true;tip82.role='status';dash82.prepend(tip82)
dash82.setAttribute('aria-label','經理用量儀表板')
$('#left').append(dash82);document.body.append(modal82)
dash82.querySelector('.launch82').onclick=()=>open82()
dash82.querySelector('.past82').onclick=()=>archive82()
function flash82(msg,delay=5200){
 clearTimeout(timer82)
 tip82.className='tip82';tip82.textContent=msg;tip82.hidden=false
 timer82=setTimeout(()=>{tip82.hidden=true;warn82()},delay)
}
function warn82(){
 if(swap83)return
 const key=meter82.sid||'local'
 if(!(meter82.context>=80)){dismiss82='';if(tip82.classList.contains('high82'))tip82.hidden=true;return}
 if(!tip82.hidden||key===dismiss82)return
 tip82.hidden=false;tip82.className='tip82 high82'
 const x=item('button','稍後'),y=item('button','預覽交接')
 x.onclick=()=>{dismiss82=key;tip82.hidden=true}
 y.onclick=()=>open82()
 tip82.replaceChildren(item('span','上下文已用 '+meter82.context+'%，建議先整理進度。'),y,x)
}
function renderMeter82(v){
 if(meter82.at&&v.at&&meter82.at===v.at&&meter82.sid===v.sid&&meter82.model===v.model&&meter82.effort===v.effort&&meter82.effortSource===v.effortSource)return
 meter82=v
 const model=dash82.querySelector('strong'),eff=dash82.querySelector('.eff82')
 model.textContent=v.model||'模型未回報';model.title=model.textContent
 const level=typeof v.effort==='string'?v.effort.trim():''
 const from=level?(v.effortSource||'live'):'missing'
 const name=level.toLowerCase()==='xhigh'?'XHigh':level.replace(/^./,s=>s.toUpperCase())
 const source=from==='turn'?' · 上輪':from==='launch'?' · 啟動值':''
 const tip=from==='turn'?'取自這個經理對話最近回合的紀錄，等待即時回報。':
  from==='launch'?'這是本次啟動時指定的強度，尚未收到經理的實際回報。':
  from==='missing'?'經理尚未回報推理強度。右欄 Tab → M 可查看下次啟動的設定。':
  '目前經理的 CLI 回報值。交接確認後會切換到新經理。'
 eff.dataset.source=from
 eff.textContent='推理 '+(name||'未回報')+source
 eff.title=tip
 eff.setAttribute('aria-label',eff.textContent+'。'+tip)
 if(enabled843){
  let next=dash82.querySelector('.nextPreview')
  if(!next){next=item('span','','nextPreview');eff.after(next)}
  next.textContent='下次　'+savedPreview(v)
  next.title='目前經理以 CLI 回報為準。下一次啟動經理將套用 '+savedPreview(v)
  next.hidden=!v.nextPreview
 }
 for(const {el,key,label} of gauges82){
  const n=v[key],ok=Number.isFinite(n)&&n>=0&&n<=100
  el.querySelector('b').textContent=ok?((key==='context'&&v.estimate?'≈':'')+n+'%'):'—'
  el.querySelector('i').style.width=(ok?n:0)+'%'
  el.classList.toggle('high',key==='context'&&n>=80)
  el.title=ok?(v.estimate&&key==='context'?'依最近一輪 token 數估算':label+' · 已使用比例'):'暫無可核對的資料'
 }
 warn82()
}
// A visual visit never signals completion to the controller.
window.PM81.motion82=()=>-1
window.PM81.pose82=actor=>{actor.pmGrip82=null}
function play82(phase,key){
 window.PM81.space831?.handoff(phase,key)
}

function action82(text,fn,cls=''){
 const b=item('button',text,cls);b.type='button';b.onclick=fn
 return b
}
let previous82,view82=0,saving82=false
function discard82(root){
 root.querySelectorAll('button,textarea,input').forEach(el=>{el.onclick=null;el.onchange=null})
 root.replaceChildren()
}
function modalPage82(label,history=false){
 preview843=null
 if(!modal82.open)previous82=document.activeElement
 const top=item('div','','header82')
 top.append(item('strong',label),item('span','','grow'),action82(history?'交接預覽':'交接紀錄',()=>history?open82():archive82()),action82('×',()=>modal82.close(),'close82'))
 top.lastChild.setAttribute('aria-label','關閉')
 const content=item('div','整理中…','body82')
 discard82(modal82);modal82.append(top,content)
 if(!modal82.open)modal82.showModal()
 return content
}
modal82.addEventListener('keydown',ev=>{ev.stopPropagation()})
modal82.addEventListener('cancel',e=>{if(saving82)e.preventDefault()})
modal82.addEventListener('close',()=>{
 if(modal82.open)return
 preview843=null;view82++
 discard82(modal82)
 if(previous82?.isConnected&&previous82!==document.body)previous82.focus();else $('#right').focus()
})
async function archive82(){
 const body=modalPage82('交接紀錄',true),ref=++view82
 try{
  const d=await api({op:'handoffList'})
  if(ref!==view82)return
  body.replaceChildren(item('p',d.path,'dim82'))
  if(!d.rows.length)body.append(item('p','還沒有紀錄。可以先在交接預覽儲存一份摘要。'))
  for(const r of d.rows){
   const a=action82(r.date+'　·　'+Math.ceil(r.bytes/1024)+' KB',async()=>{
    try{
     const entry=await api({op:'handoffRead',name:r.name})
     if(ref!==view82)return
     const back=action82('‹ 回到紀錄',archive82),txt=item('pre',entry.text,'brief82')
     txt.tabIndex=0;body.replaceChildren(back,txt,item('p',entry.name,'dim82'));back.focus()
    }catch(e){body.textContent=e.message}
   },'record82')
   a.append(item('span','查看 ›'));body.append(a)
  }
  body.querySelector('button')?.focus()
 }catch(e){body.textContent=e.message}
}
async function open82(only=false){
 if(swap83){flash82('已在交接中，請查看左側進度。');return}
 const ref=++view82,body=modalPage82(only?'儲存摘要':'雙階段交接')
 try{
  const d=await api({op:'handoffPreview'})
  if(view82!==ref)return
  const stats=item('div','','stats82')
  stats.append(item('b','未結 '+d.open),item('b','待回答 '+d.ask),item('span','保留原工單及執行對話'))
  const text=item('pre',d.text,'brief82');text.tabIndex=0
  const memo=item('textarea','','note82')
  memo.maxLength=1200;memo.rows=2;memo.placeholder='補充下一步或限制（選填，請勿放入機密）'
  const help=item('div','儲存前請核對摘錄與 Git 資訊。摘要存於 '+d.path,'dim82')
  const check=item('input');check.type='checkbox'
  const ok=item('label','','idle82');ok.append(check,item('span','我已確認經理閒置、沒有未送出的輸入。同意雙方使用模型額度核對。新經理複述、原經理核准且新經理確認接手後，才會關閉原經理。'))
  const controls=item('div','','actions82'),err=item('div','','error82')
  const refresh=action82('重新整理',()=>open82(only)),save=action82('只存摘要',()=>submit82(false),only?'primary82':''),move=action82('開始雙階段交接',()=>submit82(true),'primary82')
  move.disabled=true
  check.onchange=()=>move.disabled=!check.checked
  controls.append(refresh,item('span','','grow'),save)
  body.replaceChildren(stats,text,memo,help)
  if(!only){
   if(track843){
    const status=item('div','','dim82')
    status.setAttribute('role','status')
    const confirmIdle=()=>{
     check.disabled=true;check.checked=false;move.disabled=true
    }
    let loading=false,stale=false,updated=false,checkedAt=0
    const sync=m=>{
     if(view82!==ref||saving82||loading||!modal82.open)return
     const changed=!!m.revision843&&m.revision843!==d.revision843
     const screen=screenState843()
     const local=({draft:'左欄尚有未送出的輸入',permission:'左欄有權限或選單待確認',working:'正在等待經理回覆',blocked:'等待終端傳輸完成'})[screen]
     const reason=m.busyReason843||local||(m.busy?'經理處理中':'')
     if(!d.canMove||reason||changed||stale){
      confirmIdle()
      status.textContent=!d.canMove?'請在桌面或網頁互動終端交接。':reason?reason+' · 狀態會自動更新':stale?'請重新整理後核對。':'工單或對話已更新，重新取得摘要中…'
      if(!reason&&changed&&!stale&&Date.now()-checkedAt>2000)reload()
     }else{
      check.disabled=false
      status.textContent=(updated?'摘要已更新，請重新核對。':'目前可以確認交接。')+(m.inbox843?'　仍有待讀通知　'+m.inbox843:'')
     }
    }
    async function reload(){
     if(loading||saving82||view82!==ref)return
     loading=true;checkedAt=Date.now();confirmIdle();refresh.disabled=true;save.disabled=true
     try{
      const data=await api({op:'handoffPreview'})
      if(view82!==ref||!modal82.open)return
      Object.assign(d,data);stale=false;updated=true;err.textContent=''
      const fresh=item('pre',d.text,'brief82');fresh.tabIndex=0
      body.querySelector('.brief82')?.replaceWith(fresh)
      stats.replaceChildren(item('b','未結 '+d.open),item('b','待回答 '+d.ask),item('span','保留原工單及執行對話'))
     }catch(e){stale=true;err.textContent=e.message}
     finally{
      loading=false;save.disabled=stale;refresh.disabled=false
      sync(d)
     }
    }
    refresh.onclick=reload;preview843=sync
    body.append(status,ok);controls.append(move)
    sync(d)
   }else if(d.canMove&&!d.busy){body.append(ok);controls.append(move)}
   else body.append(item('div',d.busy?'經理忙碌中，請等回覆完成後重新整理。':'請在桌面或網頁互動終端交接。','dim82'))
  }
  body.append(err,controls);text.focus({preventScroll:true})
  async function submit82(start){
   if(saving82||start&&(!check.checked||check.disabled))return
   err.textContent=''
   saving82=true
   const buttons=[...modal82.querySelectorAll('button,input,textarea')]
   buttons.forEach(b=>b.disabled=true)
   try{
    if(start){
     if(track843&&['draft','permission','working','blocked'].includes(screenState843()))throw Error('請先處理經理回覆、左欄輸入或權限提示。')
     if(clientError||halted||busy||queued||(!embedded&&input.value.trim()))throw Error('請先處理左欄的連線或輸入。')
     if(embedded){
      hold82=true;clearTimeout(wake)
      for(let i=0;awake&&i<105;i++)await new Promise(r=>setTimeout(r,20))
      if(awake||pending||queued||clientError||halted)throw Error('終端傳輸中，請稍後再交接。')
     }
    }
    const reply=await api({op:start?'handoffStart':'handoffSave',ticket:d.ticket,confirm:true,note:memo.value,seq,page,idle:check.checked})
    if(start&&reply.started){
     ver=-1;previous82=embedded?terminal.term.textarea:input;modal82.close()
     sync83(reply.relay)
    }else{modal82.close();flash82('摘要已儲存，可從交接紀錄查看。原對話保持開啟。')}
   }catch(e){check.checked=false;err.textContent=e.message}
   finally{
    saving82=false;hold82=false;buttons.forEach(b=>b.disabled=false);move.disabled=!check.checked
    if(embedded)kick()
   }
  }
 }catch(e){body.textContent=e.message}
}

// Workstation gestures. Walking and handoff poses take precedence.
window.PM81.aisle82=(actor,i,focus,toon,centers,time)=>{
 const {body,head,legs,stamp,casefile:doc,lens,phone}=actor
 const t=window.PM81?.space831?.quiet834()?0:time
 const beat=Math.sin(t*2.8),r=Math.cos(t*1.7)
 // Targets are in body space. Moving a prop also moves the fingers.
 const hands=actor.handTargets833||(actor.handTargets833=[null,null])
 hands[0]=hands[1]=null
 function grip(side,obj,x,y,z){
  const p=obj.position,a=obj.rotation.z
  hands[side<0?0:1]=[p.x+x*Math.cos(a)-y*Math.sin(a),p.y+y*Math.cos(a)+x*Math.sin(a),p.z+z]
 }
 if(i!==focus){
  if(i===3&&lens.visible){
   // In the team review pose the glass switches to the other hand.
   const hand=lens.position.x<0?-1:1
   grip(hand,lens,0,-.066,-.025)
   if(stamp.visible)grip(-hand,stamp,0,.064,-.021)
  }
  if(i===1&&phone.visible)grip(-1,phone,-.114,-.119,.026)
  if((i===0||i===1)&&doc.visible)grip(1,doc,.342,-.184,.003)
  return
 }
 body.position.set(centers[i]*(toon?1.046:1),(toon?.085:0)+.024*beat,-.12)
 body.rotation.y=(i<2?.07:-.07)+.04*r
 legs.forEach(leg=>leg.rotation.x=0)
 head.rotation.y=.11*r+(i===0?.13:i===3?-.13:0)
 head.rotation.x=.093+beat*.046
 const s=body.scale
 if(i===0){
  doc.visible=true
  doc.position.set(.78,toon?1.815+.06*r:1.68+.072*r,1.08);doc.rotation.z=-.16+.085*r
  grip(1,doc,.345,-.17,.006)
  hands[0]=[-.43/s.x,(1.301-body.position.y)/s.y,1.14/s.z]
 }else if(i===1){
  phone.visible=true;doc.visible=true
  phone.position.set(toon?-1.51:-1.04,(toon?2.43:2.13)+.07*r,toon?.76:.55)
  phone.rotation.z=-.07+.07*beat
  doc.position.set(toon?.81:.71,(toon?1.80:1.58)+.057*r,toon?1.39:1.13)
  grip(-1,phone,-.123,-.119,.037)
  grip(1,doc,.344,-.125,.004)
 }else if(i===2){
  head.rotation.x=.138+.039*r
  for(let j=0;j<2;j++){
   const side=j?1:-1
   hands[j]=[side*(.394+.086*Math.cos(t*3.25+j))/s.x,
    (1.102+.215*s.y+.059*Math.sin(12*t+j*2.67)-body.position.y)/s.y,1.25/s.z]
  }
 }else{
  stamp.visible=true;lens.visible=true
  stamp.position.set(-.49/s.x,(1.036-body.position.y)/s.y+.267+.307*Math.abs(beat),1.26/s.z)
  lens.position.set(1.052/s.x,(1.662+.102*r-body.position.y)/s.y,1.116/s.z)
  lens.rotation.z=-.129+.13*beat
  grip(-1,stamp,0,.066,-.014)
  grip(1,lens,0,-.055,-.015)
 }
}

const discover82=item('span','點光點探索','discover82')
$('.officebar strong').after(discover82)
const links82=[['index','plan'],['mail','phone'],['watch','diff'],['verify','review']]
const names82=['迪西 · 派工桌','丁丁 · 聯絡站','小波 · 開發桌','拉拉 · 審查桌']
const actions82={index:'查看派工板',plan:'開啟經理計畫',mail:'查看通知匣',phone:'查看待回答',watch:'監控多項任務',diff:'查看程式碼差異',verify:'查看驗收依據',review:'查看審查意見'}
let marks82=[],marksKey82=''
function hotspots82(focus,points){
 const key=String(focus),stage=$('#stage')
 if(role83!==focus){
  role83=focus
  discover82.textContent=focus<0?'點光點探索':'拖曳看同事 · 再點回全景'
  stage.title=focus<0?'點角色前往座位':'左右拖曳看同事，滾輪縮放，再點已選角色回全景'
 }
 if(key!==marksKey82||!marks82[0]?.isConnected){
  marks82.forEach(x=>x.remove());marksKey82=key
  marks82=(focus<0?names82:links82[focus]).map((a,i)=>{
   const title=focus<0?'前往'+a:actions82[a]
   const b=action82('',()=>focus<0?document.querySelector('[data-person="'+i+'"]').click():window.PM81.object82(a),'dot82')
   b.setAttribute('aria-label',title);b.append(item('span',title))
   stage.append(b)
   return b
  })
 }
 marks82.forEach((el,i)=>{
  const pos=points[i]
  const hide=!pos||pos.x<.01||pos.x>.99||pos.y<0||pos.y>1
  if(el.hidden!==hide)el.hidden=hide
  if(el.hidden)return
  const left=(100*Math.max(.035,Math.min(.965,pos.x))).toFixed(1)+'%'
  if(el.style.left!==left)el.style.left=left
  const top=(100*Math.max(.08,Math.min(.91,pos.y))).toFixed(1)+'%'
  if(el.style.top!==top)el.style.top=top
  const align=pos.x<.24?'l':pos.x>.76?'r':'c'
  if(el.dataset.align!==align)el.dataset.align=align
  el.classList.toggle('lower82',pos.y>.72)
 })
}
window.PM81.hot82=hotspots82
window.PM81.view82=(actors,cam,focus,project,desks)=>{
 const point=(m,x,y,z)=>{const p=project(x,y,z).applyMatrix4(m.matrixWorld).project(cam);return {x:(p.x+1)/2,y:(1-p.y)/2}}
 if(focus<0)return hotspots82(-1,actors.map(o=>{const p=point(o.body,1.02,3.72,0);p.y=Math.min(.18,p.y);return p}))
 const a=actors[focus]
 const first=point(desks,[-4.86,-1.95,1.78,4.04][focus],focus%2?1.22:1.58,1.58)
 const second=focus===1&&a.phone.visible?point(a.phone,-.15,0,.03):focus===3?point(a.lens,.22,.1,0):focus===2?point(a.body,-.74,1.32,.95):point(a.casefile,.21,.04,.04)
 const head=point(a.head,0,0,0)
 if(Math.abs(second.x-head.x)<.07&&Math.abs(second.y-head.y)<.15)second.y=Math.min(.87,head.y+.22)
 if(Math.abs(first.x-second.x)<.064&&Math.abs(first.y-second.y)<.11){
  first.x=Math.max(.062,Math.min(.938,head.x+(head.x>.5?.143:-.143)))
  first.y=Math.max(.4,Math.min(.86,first.y))
 }
 hotspots82(focus,[first,second])
}
new MutationObserver(()=>{
 document.querySelectorAll('#people button').forEach((b,i)=>{
  b.title=b.getAttribute('aria-pressed')==='true'?'回到四人全景':'前往'+names82[i]
 })
}).observe($('#people'),{childList:true,subtree:true,attributes:true,attributeFilter:['aria-pressed']})

const labels834={manual:'手動開啟',each:'逐張驗收後',batch:'整批完成後'}
const settings834=item('dialog','','handoff82 settings834')
document.body.append(settings834)
let busy834=false,origin834=null,abandon834=null
settings834.addEventListener('keydown',e=>e.stopPropagation())
settings834.addEventListener('cancel',e=>{if(busy834)e.preventDefault()})
settings834.addEventListener('close',()=>{
 if(settings834.open)return
 const abort=abandon834
 abandon834=null
 if(abort)abort()
 discard82(settings834)
 if(origin834?.isConnected&&origin834!==document.body)origin834.focus()
 else $('#right').focus()
})
function dialog834(name,okText,warning,callback){
 if(settings834.open||busy834)throw Error('請先完成目前的操作。')
 origin834=document.activeElement
 const top=item('div','','header82'),form=item('form','','body82'),body=item('section')
 top.append(item('strong',name),item('span','','grow'))
 const cancel=action82('取消',()=>settings834.close())
 const ok=item('button',okText,warning?'danger834':'primary82')
 ok.type='submit'
 const error=item('div','','error82')
 error.setAttribute('role','alert')
 const footer=item('div','','actions82')
 footer.append(item('span','','grow'),cancel,ok)
 form.append(body,error,footer)
 settings834.setAttribute('aria-label',name)
 settings834.replaceChildren(top,form)
 form.onsubmit=async e=>{
  e.preventDefault()
  if(busy834||ok.disabled)return
  busy834=true;cancel.disabled=true;ok.disabled=true
  try{
   const msg=await callback(form)
   ver=-1;abandon834=null;settings834.close()
   if(msg)flash82(msg,6800)
  }catch(e){
   error.textContent=e.message+(warning?' 請關閉本視窗後重新核對。':'')
   if(warning)cancel.textContent='關閉'
   else ok.disabled=false
   ver=-1
  }finally{busy834=false;cancel.disabled=false}
 }
 return {body,ok}
}
// Secondary menus only. Settings never submit a prompt to a terminal.
// All fields are built as text nodes. No native prompt, no modal keystrokes
// routed to a running CLI. Nested confirmations preserve their parent form.
function choose845(title,description,apply,opt={}){
 if(document.querySelector('.dialog845[open]'))return Promise.resolve(null)
 return new Promise(resolve=>{
  const prev=document.activeElement,d=item('dialog','','handoff82 dialog845'),body=item('div','','body82')
  d.setAttribute('aria-label',title)
  const top=item('div','','header82'),heading=item('div'),close=action82('×',finish,'close82')
  close.setAttribute('aria-label','關閉')
  heading.append(item('strong',title))
  if(opt.versions)heading.append(item('small','安裝時會關閉目前的經理視窗。'))
  top.append(item('span',opt.versions?'↓':opt.danger?'!':'✓','symbol845'),heading,item('span','','grow'),close)
  const foot=item('div','','actions82'),cancel=action82(opt.cancel||'取消',finish),error=item('div','','error82')
  if(opt.versions){
   const versions=item('div','','versions845')
   opt.versions.forEach((v,i)=>{
    const part=item('div')
    if(i)versions.append(item('span','→'))
    part.append(item('small',i?(opt.rollback?'回復版本':'更新版本'):'目前版本'),item('b',v))
    versions.append(part)
   })
   body.append(versions)
  }
  body.append(item('p',description,'copy845'))
  let field,answer=null
  if(opt.choices){
   field=item('select','','field845')
   for(const [value,text] of opt.choices){const entry=item('option',text);entry.value=value;field.append(entry)}
   if(opt.value!=null)field.value=String(opt.value)
  }else if(opt.input){
   field=item(opt.input==='number'?'input':'textarea','','field845')
   if(opt.input==='number'){field.type='number';field.min='0';field.max='9999999999';field.step='1'}
   else{field.maxLength=opt.limit||600;field.rows=4}
   field.value=opt.value??''
  }
  if(field){
   field.setAttribute('aria-label',title);body.append(field)
   if(opt.presets){
    const chips=item('div','','pmChips844')
    for(const [value,label] of opt.presets)chips.append(action82(label,()=>{field.value=value;field.focus()}))
    body.append(chips)
   }
  }
  if(opt.sample)body.append(item('pre',opt.sample,'sample845'))
  const ok=action82(apply,()=>{
   if(field&&(!field.value.trim()||!field.checkValidity())){error.textContent='請確認內容與數值範圍。';field.focus();return}
   answer=field?field.value.trim():true;finish()
  },opt.danger?'danger834':'primary82')
  if(opt.check){
   const check=item('input'),label=item('label','','idle82')
   check.type='checkbox';ok.disabled=true
   check.onchange=()=>{ok.disabled=!check.checked}
   label.append(check,item('span',opt.check));body.append(label)
  }
  error.setAttribute('role','alert')
  foot.append(item('span','','grow'),cancel,ok)
  d.append(top,body,foot);body.append(error)
  d.onkeydown=e=>e.stopPropagation()
  // Release the ticket action before a following shortcut. The native close
  // event can arrive a frame later than Escape or a button click.
  function finish(){
   if(!d.isConnected)return
   if(d.open)d.close()
   d.remove()
   if(prev?.isConnected)prev.focus()
   resolve(answer)
  }
  d.addEventListener('cancel',e=>{e.preventDefault();finish()})
  d.addEventListener('close',finish,{once:true})
  document.body.append(d);d.showModal();(field||cancel).focus()
 })
}
function closeQuestion845(){
 return choose845('結束經理與看板？','尚未送出的文字會遺失，執行中的工作也會停止。','結束經理',{danger:true,cancel:'繼續工作'})
}
// Leave native links inert in WebView2. Only HTTP(S) may leave an explicit browser view.
window.pmExternal845=async uri=>{
 let link
 try{link=new URL(uri)}catch{return}
 if(!['https:','http:'].includes(link.protocol)||link.username||link.password)return
 if(desktop){await choose845('終端連結','請核對下列網址，再複製到核准的瀏覽器。','知道了',{sample:link.href});return}
 if(await choose845('開啟外部連結？','即將離開本機介面，請先核對網址。','開啟連結',{sample:link.href}))window.open(link.href,'_blank','noopener,noreferrer')
}
function code845(t){return enabled843&&t?.code||t?.id||''}
function historyPanel845(options,prefs,claude){
 const history=item('details','','history845'),caption=item('summary'),content=item('div'),notice=item('div','','dim82')
 const tools=item('div','','line845'),refresh=action82('重新核對',()=>execute('list')),clean=action82('清理空白紀錄',()=>execute('empty')),undo=action82('復原移出',()=>execute('undo'))
 const entries=item('div'),count=n=>{caption.textContent='經理對話　'+n+' 筆'}
 count(prefs.items?.length||0)
 undo.hidden=true;clean.disabled=true
 tools.append(refresh,clean,undo)
 notice.setAttribute('role','status')
 content.append(tools,notice,entries,item('small','只移出清單會保留原對話。清理空白紀錄會保留待核對與使用中的項目。'))
 history.append(caption,content);options.append(history)
 let empty=[],loading=false
 const call=(action,data={})=>api({op:'history845',action,...data})
 function draw(list){
  const rows=list.items||[]
  count(rows.length)
  empty=rows.filter(x=>x.state==='empty'&&!x.active&&!x.pending).map(x=>x.key)
  entries.replaceChildren()
  if(!list.current)entries.append(item('div','本次尚無可核對的訊息。送出第一則訊息並寫入本機後才會列入。','quiet845'))
  for(const row of rows){
   const section=item('div','','entry845'),head=item('div','','head845'),buttons=item('div','','line845')
   const state=row.pending?'待驗證刪除':row.active?'使用中':row.state==='valid'?'本機可讀':row.state==='empty'?'已確認空白':'待核對'
   head.append(item('strong',row.title),item('span',state,'tag845 '+(row.pending||row.state==='unknown'?'check845':'')))
   const info=item('small',(row.active?'本次　':'')+new Date(row.at).toLocaleString('zh-TW')+'　·　'+row.id.slice(-6))
   info.title=row.id
   section.append(head,info)
   if(row.pending)buttons.append(action82('核對刪除結果',()=>execute('verify',row)))
   else{
    if(row.state==='valid'&&!(claude&&row.active))buttons.append(action82('桌面開啟',()=>execute('open',row)))
    if(!row.active){
     buttons.append(action82('僅移出本清單',()=>execute('hide',row)))
     if(row.state==='valid')buttons.append(action82(claude?'回收原對話':'刪除原對話',()=>execute('delete',row),'remove845'))
    }
    if(row.state==='unknown')section.append(item('small','無法確認本機對話內容，請核對帳號及工作目錄。'))
    else if(row.note&&row.state==='valid')section.append(item('small',row.note))
   }
   section.append(buttons);entries.append(section)
  }
 }
 async function execute(action,row){
  if(loading||busy834||!settings834.open)return
  loading=true;busy834=true
  const footer=bodyButtons()
  footer.forEach(b=>b.disabled=true)
  content.inert=true;notice.textContent='正在核對本機紀錄…'
  let report=''
  try{
   const key=row?{id:row.id,key:row.key}:{}
   let response
   if(action==='open')response=await api({op:'openManager843',id:row.id})
   if(action==='empty'&&empty.length&&await choose845('清理空白紀錄？','從清單移出 '+empty.length+' 筆已確認空白的舊紀錄。原對話和工單都會保留。','移出清單'))response=await call('empty',{keys:empty})
   if(action==='delete'){
    const preview=await call('preview',key)
    if(preview.id!==row.id||!preview.token)throw Error('對話已變更，請重新核對。')
    const copy=claude?'本機紀錄將移至 Pixel Manager 回收區。雲端對話、專案與工單都會保留。':'將永久刪除這一筆 Codex 經理原對話，無法復原。保留專案、工單與派工文件。刪除後會核對本機紀錄和索引，桌面版側欄可能需要重開才會更新。'
    if(await choose845(claude?'回收經理原對話？':'刪除經理原對話？',copy,claude?'移至回收區':'永久刪除',{danger:true,sample:preview.title+'\n'+new Date(row.at).toLocaleString('zh-TW')+'\n'+row.id,check:'我已關閉原對話，並核對了這筆紀錄。'})){
     response=await call('delete',{...key,token:preview.token,closed:true})
    }
   }
   if(['hide','undo','verify'].includes(action))response=await call(action,key)
   if(response){undo.hidden=!response.undo;report=response.message;ver=-1}
  }catch(e){report=e.message}
  try{draw(await call('list'))}catch(e){report=report||e.message}
  finally{
   loading=false;busy834=false;content.inert=false
   footer.forEach(b=>b.disabled=false)
   clean.disabled=!empty.length;notice.textContent=report||'只列出最近的經理紀錄。'
  }
 }
 function bodyButtons(){return options.closest('form').querySelectorAll('.actions82 button')}
 history.ontoggle=()=>{if(history.open)execute('list')}
}

function desktopOptions843(body,group){
 const prefs=cache?.desktop843||{}, claude=cache?.vendor==='claude'
 const options=item('div','','session843')
 function toggle(key,label,value){
  const line=item('label'),box=item('input')
  box.type='checkbox';box.checked=!!value;box.name=key
  line.append(box,item('span',label));options.append(line)
  return box
 }
 const onExit=toggle('manager843','經理正常結束後，在桌面版開啟原對話',prefs.auto)
 const exitLabel=item('small')
 const refreshExit=()=>{exitLabel.textContent=onExit.checked?'輸入 /exit 後，會要求桌面版開啟這位經理的原對話。':'輸入 /exit 只結束經理。原工單與審查的開啟時機分開設定。'}
 onExit.onchange=refreshExit;refreshExit();options.append(exitLabel)
 const audit=toggle('review843','審查完成時也開啟審查對話',prefs.review)
 const sync=(chosen=false)=>{
  const manual=group.querySelector(':checked')?.value==='manual'
  audit.disabled=manual
  if(manual){
   audit.checked=false
   if(chosen){onExit.checked=false;refreshExit()}
  }
 }
 group.addEventListener('click',e=>{if(e.target.matches('input[type="radio"]'))sync(true)})
 group.addEventListener('change',()=>sync(true))
 sync()
 options.append(item('small',claude?'Claude 無法同時接管正在使用的對話。儲存後待工作及交接完成，在左欄輸入 /exit。':'在左欄輸入 /exit 正常結束。開啟要求送出後，請在桌面版核對內容。'))
 historyPanel845(options,prefs,claude)
 body.append(options)
}
function economyPanel843(host){
 if(!cache?.desktop843||!['codex','claude'].includes(cache.vendor)||host.querySelector('.cost843'))return
 const bill=cache.bill,panel=item('section','','cost843')
 const toggle=action82('',async()=>{
  toggle.disabled=true
  const value=!cache.desktop843.economy
  try{
   const response=await api({op:'economy843',value})
   if(cache?.desktop843)cache.desktop843.economy=value
   note.textContent=response.message;ver=-1;refresh()
  }catch(e){note.textContent=e.message}
  finally{toggle.disabled=false}
 })
 const refresh=()=>{toggle.textContent='節省額度　'+(cache?.desktop843?.economy?'已開啟':'已關閉');toggle.setAttribute('aria-pressed',String(!!cache?.desktop843?.economy))}
 refresh()
 const note=item('small','開啟後，推理最高 Medium，縮短重複紀錄，重用相同報告的相同審查。經理於下次啟動生效。')
 panel.append(item('strong','三個角色已回報合計　'+(Number.isFinite(bill.combined843)?bill.combined843.toLocaleString():'未回報')),toggle,note,item('small','不含缺值。原生經理採累積回報的增量，預警只計本輪執行與審查。帳戶配額以平台為準。'))
 host.append(panel)
}
new MutationObserver(()=>{
 if(!menu82.open||!cache?.desktop843||content82.querySelector('.tools71'))return
 if(menu82.querySelector('h2,h3,strong')?.textContent.includes('Token 用量')||content82.textContent.includes('本輪工單合計'))economyPanel843(content82)
}).observe($('#modal .content'),{childList:true})

function modes834(){
 const chosen=cache?.desktopMode||'each'
 const {body}=dialog834('對話開啟方式','儲存方式',false,async form=>{
  const value=form.elements.mode834.value
  const manager843=form.elements.manager843.checked,review843=form.elements.review843.checked
  const r=await api({op:'desktopMode',value,manager843,review843})
  if(cache){cache.desktopMode=r.mode;if(cache.desktop843)Object.assign(cache.desktop843,{auto:manager843,review:review843})}
  return '已儲存 · 工單'+labels834[r.mode]+(manager843?' · /exit 開啟經理對話':' · /exit 只結束經理')
 })
 const group=item('div','','choices834')
 group.setAttribute('role','radiogroup');group.setAttribute('aria-label','開啟時機')
 for(const [i,[v,explain]] of [
  ['manual','從歷史工單選擇「桌面開啟」。選擇手動會取消自動開啟與排隊要求。可另勾選經理續談。'],
  ['each','經理每驗收一張工單，就開啟那一張的原對話。'],
  ['batch','同批工單全部結案後依序開啟。若有待回答或受阻的工單，會先等待。']
 ].entries()){
  const row=item('label'),radio=item('input'),desc=item('span')
  radio.type='radio';radio.name='mode834';radio.value=v;radio.checked=v===chosen
  desc.append(item('strong',labels834[v]+(v==='each'?'　·　預設':'')),item('small',explain))
  row.append(radio,desc,item('kbd',String(i+1)));group.append(row)
 }
 group.onkeydown=e=>{
  if(!e.ctrlKey&&!e.altKey&&!e.metaKey&&/^[1-3]$/.test(e.key)){
   e.preventDefault();const radio=group.querySelectorAll('input')[Number(e.key)-1]
   radio.click();radio.focus()
  }
 }
 body.append(group,item('p','目前排隊 '+(cache?.desktopPending||0)+' 張。只影響這個看板。切換後不會重開舊工單，也不會重新派工。','dim82'))
 desktopOptions843(body,group)
 if(cache?.vendor==='claude')body.append(item('p','需要支援桌面續談的 Claude Code 與帳號。','dim82'))
 settings834.showModal()
 group.querySelector('input:checked').focus()
}
// Each confirmed row uses its own expiring preview and API call.
async function cleanupDialog843(one,full=false){
 if(settings834.open||busy834||!['codex','claude'].includes(cache?.vendor))return
 const cards=one?[one]:[...cache.active,...cache.past].filter(t=>t.purgeOK)
 if(!cards.length)return info('目前沒有可以清理的卡片。請先完成工作或核對待答狀態。')
 origin834=document.activeElement
 const dlg=settings834, name=one?(full?(one.clearing?'接續清理':'刪對話、卡與文件'):'核對原對話'):'批次清理', top=item('div','','header82'), panel=item('div','','body82')
 const progress=item('p','','dim82'), rows=item('div','','choices834'), foot=item('div','','actions82')
 progress.setAttribute('role','status')
 const close=action82('取消',()=>dlg.close()),next=action82('預覽清單',null,'primary82')
 const tokens=new Set(),plans=[],selected=new Set(),checks=[]
 const reviews=cards.filter(t=>t.role===3||!!t.reviewOf)
 const retained=()=>reviews.filter(t=>!selected.has(t)).length
 const reviewHint=()=>!one&&retained()?'　另保留 '+retained()+' 張未勾選的審查票及其文件。':''
 abandon834=()=>{for(const token of tokens)api({op:'cancelPurge',token}).catch(()=>{})}
 top.append(item('strong',name))
 panel.append(progress,rows,foot);foot.append(close,item('span','','grow'),next)
 dlg.setAttribute('aria-label',name);dlg.replaceChildren(top,panel)
 const status=(el,msg,fail=false)=>{el.textContent=msg;el.className=fail?'error82':'dim82'}
 function lock(v){busy834=v;close.disabled=v;next.disabled=v}
 function validate(){
  next.disabled=busy834||!plans.length||!checks.length||checks.some(x=>!x.checked)
 }
 async function commit(){
  validate()
  if(busy834||next.disabled)return
  lock(true)
  for(const box of checks)box.disabled=true
  let ok=0,index=0,stop=false
  const cancelRemaining=action82('停止後續清理',()=>{stop=true;cancelRemaining.disabled=true})
  if(plans.length>1)foot.insertBefore(cancelRemaining,next)
  try{
   for(const {t,p,report} of plans){
    if(stop){status(report,'已略過，未送出刪除要求。');continue}
    status(progress,'核對中 '+(++index)+' / '+plans.length+'　'+code845(t))
    try{
     const result=await api({op:'purge',...ref(t),token:p.token,closed:true,approval844:approval844(t,p,'purge'),confirm:p.thread})
     tokens.delete(p.token)
     if(!result?.checked?.card||result.checked.files!==p.files.length||!['absent','deleted','recycled'].includes(result.checked.conversation)){
      throw Error('未收到完整核對結果。請先核對看板，勿重複刪除。')
     }
     status(report,'✓ '+result.message);ok++
    }catch(e){status(report,code845(t)+'　'+e.message,true)}
   }
  }finally{
   cancelRemaining.remove();checks.forEach(b=>b.closest('label')?.remove())
   for(const {report} of plans){
    const section=report.parentElement
    section.replaceChildren(section.firstChild,report)
   }
   ver=-1;lock(false);next.hidden=true;close.textContent='關閉'
   status(progress,'核對完成 '+ok+' 張。未完成 '+(selected.size-ok)+' 張，請查看各張結果。'+reviewHint(),ok!==selected.size)
   close.focus({preventScroll:true});dlg.scrollTop=0
  }
 }
 async function preview(){
  if(!selected.size||selected.size>20||busy834)return
  lock(true);rows.replaceChildren();rows.className='';next.hidden=true
  let index=0
  try{
   for(const t of selected){
    status(progress,'核對預覽 '+(++index)+' / '+selected.size+'　'+code845(t))
    const row=item('section','','preview834'), report=item('p','','dim82')
    row.append(item('strong',code845(t)+'　'+t.project+'　'+t.title),item('code',t.thread))
    if(index>1)rows.append(item('hr',''))
    rows.append(row)
    try{
     const p=await api({op:'purgePreview',...ref(t),multi:!one,inspect:!!one&&!full})
     if(one&&!full&&p.verified){status(report,p.message);continue}
     if(p.token)tokens.add(p.token)
     if(!p.token||!p.phrase||p.thread!==t.thread||p.id!==t.id||p.title!==t.title||p.project!==t.project)throw Error('工單已變更，請關閉後重新核對。')
     const files=item('div','','files834')
     files.append(item('code',p.folder))
     for(const f of p.files)files.append(item('div',f))
     row.append(item('p',p.notice,'warning834'),item('div','將移除 '+p.files.length+' 份派工文件，另保留 '+p.keepCount+' 項。','dim82'),files)
     checks.push(...cleanupConsent844(t,p,row,validate))
     plans.push({t,p,report})
    }catch(e){status(report,code845(t)+'　'+e.message,true)}
    finally{row.append(report)}
   }
  }finally{
   lock(false);close.textContent=plans.length?'取消':'關閉'
   if(plans.length){
    status(progress,'請於 5 分鐘內逐張核對。僅處理下方可確認的 '+plans.length+' 張，保留專案與匯出文件。'+reviewHint())
    const n=plans.length
    const local=plans.every(x=>x.p.localOnly)
    const msg=(local?'已核對本機範圍，':'已關閉目標對話，')+'同意清理以上 '+n+' 張卡及 '+plans.reduce((v,x)=>v+x.p.files.length,0)+' 份派工文件'
    checks.push(clickBox844(msg,validate,rows))
    next.className='danger834';next.textContent=local?'確認本機清理':one?(one.clearing?'確認並接續清理':'確認刪除'):'確認清理 '+n+' 張'
    next.onclick=commit;next.hidden=false;validate()
   }else status(progress,'本次核對未更動原對話、卡片或文件。')
   dlg.scrollTop=0
  }
 }
 if(one){selected.add(one);dlg.showModal();return preview()}
 function select(){
  next.disabled=!selected.size||selected.size>20
  status(progress,'已選 '+selected.size+' 張，最多 20 張。'+reviewHint()+' 預覽並勾選確認後才會執行。',selected.size>20)
 }
 for(const t of cards){
  const label=item('label',''),box=item('input',''),text=item('span',code845(t)+'　'+t.title)
  box.type='checkbox'
  if(reviews.includes(t))text.prepend(item('b','獨立審查　','reviewTagPreview'))
  text.append(item('small',t.project+' · '+(t.clearing?'接續清理':t.label)+' · '+t.thread.slice(-6)))
  box.onchange=()=>{if(box.checked)selected.add(t);else selected.delete(t);select()}
  label.append(box,text);rows.append(label)
 }
 next.onclick=preview;select();dlg.showModal()
}

function purge834(t){
 if(!t?.purgeOK)throw Error('請選擇可清理的工單。')
 return cleanupDialog843(t,true)
}

// Repository release notes are plain text. No HTML, links or access tokens enter this dialog.
const panel84=item('dialog','','handoff82 updates84')
panel84.setAttribute('aria-label','系統更新')
const badge84=action82('',()=>open84(),'release84')
badge84.hidden=true
$('#mode').before(badge84)
document.body.append(panel84)
let latest84,model84='',saving84=false,origin84,issue84=''
function status84(data){
 latest84=data
 badge84.hidden=!data.notify&&!data.queued
 badge84.textContent=data.queued?'已排定更新':'新版 '+(data.version||'')
 badge84.title='查看更新日誌和安裝選項'
 if(panel84.open&&!saving84)render84()
}
async function run84(action,version){
 if(saving84)return
 const change=['defer','now','rollback'].includes(action)
 if(['now','rollback'].includes(action)){
  const rollback=action==='rollback'
  if(!await choose845(rollback?'回復 Pixel Manager 版本':'更新 Pixel Manager','請先儲存尚未送出的文字，等工作完成，並關閉其他經理視窗。',rollback?'關閉經理並回復':'關閉經理並更新',{versions:[latest84?.current||'8.4.7',version],rollback,cancel:'稍後再說'}))return
  if(saving84)return
 }
 saving84=true;issue84='';panel84.setAttribute('aria-busy','true')
 try{
  const data=await api({op:'update84',action,version,confirm:change})
  status84(data)
  if(action==='later'){panel84.close();flash82('已暫停新版提醒 24 小時。')}
  if(action==='now'||action==='rollback'){panel84.close();flash82('請在啟動用的 PowerShell 查看安裝結果。')}
 }catch(e){issue84=e.message}
 finally{saving84=false;panel84.removeAttribute('aria-busy');if(panel84.open)render84()}
}
function open84(){
 if(panel84.open)return
 origin84=document.activeElement;model84='';issue84=''
 render84();panel84.showModal()
 run84('view')
}
panel84.addEventListener('close',()=>{(origin84?.isConnected?origin84:$('#right')).focus()})
function render84(){
 const d=latest84||{current:'8.4.7',status:'讀取中…',checking:true}
 const key=JSON.stringify([d,issue84])
 if(model84===key)return
 model84=key
 const focus=document.activeElement?.dataset?.update
 const top=item('div','','header82')
 const close=action82('×',()=>panel84.close(),'close82')
 close.setAttribute('aria-label','關閉')
 top.append(item('strong','系統更新'),item('span','','grow'),close)
 const box=item('div','','body82')
 const label=d.queued?'已排定 '+d.queued:d.checking?'檢查中':d.available?'可更新':'已安裝'
 const title=item('div','','version84')
 title.append(item('span','Pixel Manager '+d.current),item('b',label))
 box.append(title)
 const sub=d.checked?new Date(d.checked).toLocaleString('zh-TW',{hour12:false}):'尚未檢查'
 box.append(item('div','公開正式版  ·  YuC-L / pixel-manager  ·  '+sub,'small84'))
 const area=item('div','','releaseNotes84')
 area.append(item('strong',d.version?'版本 '+d.version+'　更新日誌':'GitHub Releases'))
 area.append(item('div',d.queued?'本次經理正常結束後套用。請先完成工單及關閉其他經理，再輸入 /exit。':d.status||''))
 if(d.notes)area.append(item('p',d.notes))
 box.append(area)
 const row=item('div','','updateRow84')
 const button=(parent,op,text,primary=false,disabled=false,target=d.version)=>{
  const node=action82(text,()=>run84(op,target),primary?'primary82':'')
  node.disabled=!!disabled;node.dataset.update=op;parent.append(node)
 }
 row.append(item('span',d.paused?'已暫停自動檢查':'每天自動檢查一次','grow'))
 button(row,d.paused?'resume':'pause',d.paused?'恢復':'暫停')
 button(row,'check','檢查更新',false,d.checking||d.queued)
 box.append(row)
 if(d.previous&&!d.queued){
  const prev=item('div','','updateRow84')
  prev.append(item('span','上一份自動備份　'+d.previous,'grow'))
  button(prev,'rollback','回復版本',false,d.busy,d.previous);box.append(prev)
 }
 if(d.last)box.append(item('div','上次操作　'+d.last,'small84'))
 if(issue84){const err=item('div',issue84,'error82');err.setAttribute('role','alert');box.append(err)}
 const buttons=item('div','','updateActions84')
 if(d.queued)button(buttons,'cancel','取消排程')
 else if(d.available){
  box.append(item('p',d.busy?'工作或檢查進行中，可等經理結束再更新。':'立即更新會關閉本次經理，請先保存輸入內容。','small84'))
  button(buttons,'later','稍後提醒')
  button(buttons,'defer','結束後更新',false,d.checking)
  button(buttons,'now','立即更新',true,d.busy)
 }
 if(buttons.childElementCount)box.append(buttons)
 panel84.replaceChildren(top,box)
 if(focus)panel84.querySelector('[data-update="'+focus+'"]')?.focus()
}

// Only while the existing board menu is up. No global first-level accelerators.
const menu82=$('#modal'),content82=$('#modal .content')
let catalogPreview=null
function savedPreview(v){
 const s=v?.nextPreview||{}
 const ceiling=s.economy&&!['none','minimal','low','medium'].includes(s.effort)
 return (s.model||'CLI 預設')+' · '+(s.effort||'模型預設')+(ceiling?' → medium（節省額度）':'')
}
function updateChoicePreview(){
 const role=$('#role'),model=$('#model'),level=$('#effort'),help=$('#modelHelp'),save=$('#saveModel')
 if(!catalogPreview||!role||!model||!level||!help||!save||help.dataset.pmPreview)return
 help.dataset.pmPreview='true'
 const notice=item('section','','choicePreview')
 const info=item('div'),next=item('div'),advice=item('small')
 notice.append(info,next,advice);help.before(notice)
 const changed=new Set()
 function update(){
  const manager=role.value==='manager'
  const current=catalogPreview.settings?.[role.value]
  const list=catalogPreview.catalog||[]
  const entry=list.find(x=>x.model===model.value)
  const orig=list.find(x=>x.model===current?.model)
  const missing=!!current?.model&&(!orig||!!current.effort&&!orig.efforts.includes(current.effort))
  const live=meter82.effortSource==='turn'?'最近回合':meter82.effortSource==='launch'?'本次啟動值':'目前回報'
  info.hidden=!manager
  info.textContent=live+'　'+(meter82.model||'尚未回報')+' · '+(meter82.effort||'強度未回報')
  const unsaved=changed.has(role.value)&&((current?.model||'')!==model.value||(current?.effort||'')!==level.value)
  const chosen=unsaved?{model:model.value,effort:level.value}:current
  next.textContent=(manager?'下次啟動':'下次執行')+'　'+savedPreview({nextPreview:{...chosen,economy:catalogPreview.economy}})+(unsaved?'　（尚未儲存）':'')
  advice.textContent=catalogPreview.problem||(missing?'先前的選項已不在清單，請重新選擇。':entry&&!entry.efforts?.length?'CLI 未列出可選強度，沿用模型預設。':'清單來自這台電腦的 CLI。重開視窗即可重新取得。')
  help.textContent=manager?'儲存後請重新啟動經理，這次對話維持原設定。':'儲存後，這個角色下次執行時才會套用。'
  if(catalogPreview.economy&&!['low','minimal','none','medium'].includes(level.value))help.textContent+=' 已開啟節省額度，啟動時會套用 medium。'
  const stale=missing&&!changed.has(role.value)
  save.disabled=!!catalogPreview.problem||stale
  let clear=$('#resetChoicePreview')
  if(stale&&!catalogPreview.problem&&!clear){
   clear=item('button','改用 CLI 預設','secondary');clear.type='button';clear.id='resetChoicePreview'
   clear.onclick=()=>{model.value='';model.dispatchEvent(new Event('change'))}
   notice.append(clear)
  }
  if(clear)clear.hidden=!stale||!!catalogPreview.problem
 }
 role.addEventListener('change',()=>{changed.clear();update()})
 for(const x of [model,level])x.addEventListener('change',()=>{changed.add(role.value);update()})
 update()
}
new MutationObserver(updateChoicePreview).observe(content82,{childList:true})

menu82.addEventListener('close',()=>{
 if(menu82.open||!content82.querySelector('.group82'))return
 discard82(content82)
})
function keys82(){return [...content82.querySelectorAll('[data-acc82]')].filter(x=>!x.disabled)}
function keyTag82(button,key){
 button.dataset.acc82=key;button.append(item('kbd',key))
 button.setAttribute('aria-keyshortcuts',key)
}
new MutationObserver(()=>{
 const grid=content82.querySelector('.tools71')
 if(!grid||!content82.querySelector('[data-fn="0"]')||content82.querySelector('.group82'))return
 const base=[...content82.querySelectorAll('[data-fn]')],views=[...grid.querySelectorAll('[data-tool]')]
 const card=selected()
 const section=(name,kind)=>{
  const field=item('section','','part847 '+kind),group=item('div','','keys847')
  field.append(item('h4',name),group)
  return {field,group}
 }
 const manager=section('經理與交接','group82'),tasks=section('工單與專案','actionsPreview'),views847=section('辦公室與檢視','views847'),system=section('設定與更新','system847')
 function button(group,label,fn,key,op){
  const b=action82(label,()=>{
   menu82.close();$('#right').focus()
   Promise.resolve().then(fn).catch(err=>flash82(err.message))
  })
  b.dataset.acc82=''
  if(op)b.dataset.boardAction=op
  if(key)keyTag82(b,key)
  group.append(b)
  return b
 }
 function existing(group,b,label,key){
  const icon=b.querySelector('svg')
  b.className=''
  b.replaceChildren()
  if(icon)b.append(icon)
  b.append(document.createTextNode(label));keyTag82(b,key);group.append(b)
 }
 for(const [key,label,fn] of [['J','經理交接',()=>open82()],['S','只存摘要',()=>open82(true)],['H','交接紀錄',archive82]])button(manager.group,label,fn,key)
 if(enabled843){
  const b=button(manager.group,'對話開啟方式',modes834,'7')
  b.title=labels834[cache?.desktopMode]||labels834.each
 }
 existing(tasks.group,base[1],'派工預覽','P')
 button(tasks.group,'工作摘要',()=>run('brief'),'','brief')
 button(tasks.group,'交叉驗收',()=>run('cross'),'C','cross')
 button(tasks.group,'新一輪',()=>run('round'),'N','round')
 if(enabled843)button(tasks.group,'批次清理',()=>cleanupDialog843(),'','cleanup')
 button(tasks.group,'工單路徑',()=>{
  if(card&&!live847(card))throw Error('工單已更新，請重新選取。')
  return run('paths',card)
 },'','paths').title=card?code845(card)+' · '+card.project:'目前沒有選取工單'
 existing(tasks.group,base[2],'專案記憶','D')
 button(tasks.group,'管理記憶',()=>run('forget'),'','forget')
 for(const [n,label] of ['智慧鏡頭','互動辦公桌','多任務監控','修改衝突','迷你懸浮窗','任務回放'].entries())existing(views847.group,views[n],label,String(n+1))
 button(views847.group,retro847?'回到一般畫面':'復古畫格',()=>style847.click(),'','retro')
 button(views847.group,hd847?'HD 畫質 · 開':'HD 畫質 · 關',quality847,'Z','quality').setAttribute('aria-pressed',String(hd847))
 existing(system.group,base[0],'模型與推理強度','M')
 existing(system.group,base[3],'Token 用量','U')
 button(system.group,'用量預警',()=>run('budget'),'','budget')
 existing(system.group,base[4],'工作位置','F')
 button(system.group,'終端欄寬',()=>run('width'),'W','width').title='下次啟動 -Classic 或 -Tab 時套用'
 existing(system.group,base[5],$('main').classList.contains('solo')?'顯示看板':'收起看板','Q')
 const updates=button(system.group,latest84?.available?'系統更新 · 新版':'系統更新',open84,'9')
 updates.title='GitHub Releases'
 const hints=item('div','工單上按右鍵或 Shift+F10 查看操作與快捷鍵　·　Esc 返回','hint82')
 content82.replaceChildren(manager.field,tasks.field,views847.field,system.field,hints)
 if(menu82.open){keys82()[0].focus({preventScroll:true});menu82.scrollTop=0}
}).observe(content82,{childList:true})

document.addEventListener('keydown',ev=>{
 if(ev.ctrlKey||ev.altKey||ev.metaKey||ev.isComposing)return
 const key=ev.key
 const stop=()=>{ev.preventDefault();ev.stopImmediatePropagation()}
 if(pop847.open||modal82.open||settings834.open||panel84.open||$('.dialog845[open]'))return
 if(menu82.open){
  const buttons=keys82()
  if(!buttons.length)return
  const idx=buttons.indexOf(document.activeElement)
  if(key==='Escape'){stop();menu82.close();$('#right').focus();return}
  if(key.startsWith('Arrow')||['Home','End'].includes(key)){
   stop();const dir=['ArrowUp','ArrowLeft'].includes(key)?-1:1
   buttons[key==='Home'?0:key==='End'?buttons.length-1:(idx+dir+buttons.length)%buttons.length].focus();return
  }
  const match=buttons.find(x=>x.dataset.acc82===key.toUpperCase())
  if(match){stop();if(!ev.repeat)match.click()}
  return
 }
 if(key==='Tab'&&!ev.shiftKey&&!$('main').classList.contains('solo')&&!$('dialog[open]')&&$('#right').contains(ev.target)&&!ev.target.closest('textarea,input,select,[contenteditable=true]')){
  if(ev.target.tagName==='BUTTON'&&!ev.target.closest('#menu'))return
  stop();$('#menu').click()
 }
},true)


// Keep two real xterms while reconciling. No automatic Enter or permission keystroke.
let mainName83='left',spawn83,side83=null,swap83=null,finished83='',phase83='',inCommit83=false,shutting83=false
let role83=-1
const strip83=item('section','','strip83')
strip83.hidden=true
strip83.setAttribute('aria-label','經理交接進度')
dash82.prepend(strip83)
const paused83=ms=>new Promise(resolve=>setTimeout(resolve,ms))
function visible83(next,focus=false){
 if(!embedded||!terminal)return
 const nextOn=!!(side83&&next)
 if(nextOn!==!!side83?.shown)++clipSerial841
 const setVisible=(el,v)=>{el.classList.toggle('shelved83',!v);el.inert=!v}
 setVisible(terminal.root83,!nextOn)
 if(side83){
  side83.shown=nextOn
  setVisible(side83.t.root83,nextOn)
 }
 strip83.querySelectorAll('[data-view]').forEach(b=>b.setAttribute('aria-pressed',String(nextOn===(b.dataset.view==='new'))))
 const current83=nextOn?side83.t:terminal
 window.PM81.focusSwap83?.(current83)
 if(focus&&!document.querySelector('dialog[open]'))current83.term.focus()
}
function release83(t){
 t.dispose()
 t.root83.remove()
}
function attach83(status){
 const root=item('div','','pty81')
 // Allocate the full pane before FitAddon measures it. The old renderer stays live offscreen.
 terminal.root83.classList.add('shelved83')
 terminal.root83.inert=true
 shell.insertBefore(root,$('.ptyNote81'))
 const name='incoming-'+status.id
 let t
 try{t=spawn83(name,root)}
 catch(e){root.remove();visible83(false,true);cancel83('無法建立新終端。');return}
 t.root83=root
 mountRail834(t)
 const s=side83={name,t,id:status.id,seq:0,queue:[],size:0,shown:false,rendered:false,pending:null,running:false,timer:0}
 t.term.onBinary?.(bytes=>{
  const a=Uint8Array.from(bytes,c=>c.charCodeAt(0))
  if(terminal===t)enqueue(a)
  else type83(s,a)
 })
 visible83(true,true)
 pump83(s)
}
function type83(s,bytes){
 if(!s||s!==side83||!bytes.length||inCommit83||shutting83)return
 if(s.size+bytes.length>131072){flash82('新經理輸入過長，請分段。');return}
 for(let k=0;k<bytes.length;k+=24576)s.queue.push(bytes.slice(k,k+24576))
 s.size+=bytes.length
}
async function pump83(s){
 if(!s||s!==side83||s.running||gone||hold82||shutting83||s.broken)return
 s.running=true
 let delay=95
 try{
  if(!s.pending){
   const bytes=s.queue.shift()||[]
   s.size-=bytes.length
   s.pending={op:'handoffTerm',ticket:s.id,format:'vt815',page,seq:++s.seq,...s.t.dims(),keys:btoa(String.fromCharCode(...bytes))}
  }
  const res=await api(s.pending)
  if(s!==side83||shutting83)return
  if(res.stage==='cancelled'||res.stage==='done'){sync83(res);return}
  if(res.seq!==s.seq||res.ended){s.broken=true;await cancel83('新經理終端中斷。');return}
  const chunks=wireFrames815(res)
  s.pending=null
  for(const bytes of chunks)await new Promise(resolve=>s.t.term.write(bytes,resolve))
  if(chunks.length){s.rendered=true;delay=12}
  s.errors=0
 }catch(e){
  delay=550
  if(s===side83&&(s.errors=(s.errors||0)+1)>=3){s.broken=true;await cancel83('新終端連線不穩。')}
 }finally{
  s.running=false
  if(s===side83&&!s.broken&&!hold82&&!shutting83)s.timer=setTimeout(()=>pump83(s),s.size?0:delay)
 }
}
function finish83(status){
 if(!swap83||status.id!==swap83.id||finished83===status.id)return
 const ok=status.stage==='done'
 if(embedded&&ok){
  if(!side83||status.nextSeq!==side83.seq){halted=true;banner('新終端已接手，請重新整理視窗以取得最新畫面。')}
  else{
   const old=terminal
   ++clipSerial841
   cancelErase844();closeReader846();draft843=false;submitting843=0
   terminal=side83.t
   mainName83=side83.name
   seq=status.nextSeq;pending=null;keys=[];queued=0
   dims=terminal.dims()
   seenOutput815=true
   release83(old)
  }
 }
 if(side83){
  const s=side83;clearTimeout(s.timer);side83=null
  if(s.t!==terminal)release83(s.t)
 }
 finished83=status.id
 swap83=null;phase83='';ver=-1
 strip83.hidden=true;strip83.replaceChildren()
 visible83(false,true)
 if(!embedded&&ok){log.replaceChildren();lastText=''}
 shutting83=false;inCommit83=false;hold82=false
 if(embedded)kick()
 play82(ok?'done':'cancelled',status.id)
 flash82(ok?status.note:(status.note||'已取消交接。')+' 本次未切換經理。',11500)
}
async function cancel83(message=''){
 if(!swap83||shutting83||inCommit83)return
 shutting83=true
 try{
  const res=await api({op:'handoffCancel',page,ticket:swap83.id})
  if(message&&res.stage==='cancelled')res.note=message
  finish83(res)
 }catch(e){shutting83=false;flash82('未收到取消確認。'+e.message)}
}
async function commit83(status){
 if(!swap83||status.id!==swap83.id||inCommit83||shutting83)return
 const s=side83
 if(embedded&&(!s||!s.rendered||s.seq<2||s.pending||s.size||s.broken||clientError||halted||queued))return
 inCommit83=true
 const cancelButton=strip83.querySelector('.cancel83')
 if(cancelButton){cancelButton.disabled=true;cancelButton.textContent='正在驗證'}
 try{
  if(embedded){
   hold82=true
   clearTimeout(wake);clearTimeout(s.timer)
   for(let n=0;n<125&&(awake||s.running);n++)await paused83(16)
   if(awake||s.running||pending||s.pending||s!==side83||clientError||s.broken||s.size||queued||halted)return
  }
  let res
  const ticket=status.id
  // An ambiguous response is resolved against the server receipt before either stream resumes.
  try{res=await api({op:'handoffCommit',page,ticket,seq,nextSeq:s?.seq})}
  catch(err){
   while(!gone&&swap83?.id===ticket){
    try{res=(await api({op:'ping',version:ver})).relay;break}
    catch{flash82('等待本機確認交接結果，輸入暫停。');await paused83(850)}
   }
  }
  if(res&&!res.active)finish83(res)
 }finally{
  hold82=false;inCommit83=false
  if(cancelButton){cancelButton.disabled=false;cancelButton.textContent='取消交接'}
  if(embedded){kick();if(side83)pump83(side83)}
 }
}
const labels83={brief:'原經理交代',recap:'新經理複述',clarify:'原經理補充',check:'原經理核對',accept:'新經理確認',ready:'驗證接手'}
function sync83(st){
 if(!st||st.id===finished83)return
 if(!st.active){if(swap83?.id===st.id)finish83(st);return}
 if(swap83&&swap83.id!==st.id)return
 swap83=st
 if(tip82.classList.contains("high82"))tip82.hidden=true
 if(embedded&&st.candidate&&!side83)attach83(st)
 const key=st.id+'/'+st.stage+'/'+st.steps
 if(key!==phase83){
  phase83=key
  const first=['brief','recap','clarify'].includes(st.stage)
  const line=item('div','','line83'),tools=item('div','','line83 controls83')
  line.append(item('b',first?'01　交代與複述':'02　核對與接手'),item('span',' · '+labels83[st.stage]),item('span','','grow'),item('time'))
  const close=action82('取消交接',()=>cancel83(),'cancel83')
  const detail=item('div',st.note||'原經理保留中，核對完成後才切換。','info83')
  detail.title=detail.textContent
  if(st.prompt&&embedded){
   detail.textContent='請先確認左欄空白，帶入指示後按 Enter。若有授權提示，請親自確認。'
   const fill=action82('帶入原經理指示',()=>{
    if(!swap83||swap83.id!==st.id||swap83.stage!=='brief'||inCommit83||clientError||halted)return
    if(/[\u0000-\u001f\u007f]/.test(st.prompt))return
    visible83(false,true)
    terminal.term.paste(st.prompt)
    fill.disabled=true;fill.textContent='請在左欄按 Enter'
   },'fill83')
   fill.title=st.prompt
   tools.append(fill)
  }else if(embedded&&side83){
   const old=action82('原經理',()=>visible83(false,true)),fresh=action82('新經理',()=>visible83(true,true))
   old.dataset.view='old';fresh.dataset.view='new'
   tools.append(old,fresh,item('span','可切換查看授權提示','hint83'))
  }
  tools.append(item('span','','grow'),close)
  strip83.replaceChildren(line,detail,tools)
  strip83.hidden=false
  if(side83&&!shell.contains(document.activeElement))visible83(st.side==='new'||st.stage==='ready')
  else if(side83)visible83(side83.shown)
  play82(st.stage,st.id)
 }
 const time=strip83.querySelector('time')
 if(time)time.textContent='剩餘 '+Math.floor(st.remain/60)+':'+String(st.remain%60).padStart(2,'0')
 if(st.stage==='ready')commit83(st)
}



// 8.4.7 • Room coordinates are shared by both engines. +X is east, -Z is north.
// Each workstation has a local origin at the chair, with +Z towards the desk.
window.PM81.space831=(()=>{
 const {sin,cos,PI,tan,atan2}=Math
 const pitch=PI/2,R=6.75,bounds=11.4
 const seats=[[0,-R,0,'北'],[-R,0,pitch,'西'],[0,R,PI,'南'],[R,0,-pitch,'東']].map(([x,z,yaw,dir],i)=>({
  x,z,yaw,dir,i,ink:['#a1e967','#bd90ff','#ff657e','#ffd05a'][i],
  point:(s,y,t)=>[x+s*cos(yaw)+t*sin(yaw),y,z+t*cos(yaw)-s*sin(yaw)]}))
 const modes=['特寫','入座','全室俯瞰'], help=['先看角色特寫，拖曳拉開鏡頭看同事','從座位向外看，拖曳轉頭','從上方確認四張桌子的位置']
 let focus=-1,mode=0
 const cast=$('#cast'),bar=item('div','','views831'),map=item('div','','map831'),rose=item('div','','rose831'),name=item('span'),arrow=item('i')
 bar.setAttribute('role','group');bar.setAttribute('aria-label','個人桌位視角')
 map.append(name,rose);rose.append(arrow);bar.hidden=map.hidden=true;cast.append(bar,map)
 const buttons=modes.map((s,i)=>{
  const el=action82(s,()=>{manual();mode=i;refresh();api.redraw?.()})
  el.title=help[i];bar.append(el);return el
 })
 const pins=seats.map(({x,z,i,dir,ink})=>{
  const el=action82('',()=>{if(i!==focus)$('[data-person="'+i+'"]').click();else api.redraw?.()})
  el.style.cssText='left:'+(50+33*x/R)+'%;top:'+(50+33*z/R)+'%;--pin:'+ink
  el.title=dir+'側　'+names82[i];el.setAttribute('aria-label',el.title);rose.append(el)
  return el
 })
 function refresh(){
  bar.hidden=map.hidden=focus<0
  if(focus<0)return
  cast.style.setProperty('--role832',seats[focus].ink)
  name.textContent=seats[focus].dir+'側 · '+short(focus)+' '+workTags[focus]
  pins.forEach((p,i)=>p.setAttribute('aria-pressed',String(i===focus)))
  buttons.forEach((b,i)=>b.setAttribute('aria-pressed',String(i===mode)))
 }
 
 const clamp=n=>Math.max(0,Math.min(1,n))
 const ramp=n=>{n=clamp(n);return n*n*(3-2*n)}
 const tween=(x,y,u)=>x+(y-x)*u
 const turn=(x,y,u)=>x+atan2(sin(y-x),cos(y-x))*u
// One playback choice for the renderer, the actors, and the cleaner.
const reduced=matchMedia('(prefers-reduced-motion: reduce)')
const key834='pm834.office.allowMotion'
let opted834=false,manualPause834=false,systemQuiet834=reduced.matches,nextMedia834=0
try{opted834=reduced.matches && localStorage.getItem(key834)==='yes'}catch{}
const quiet834=()=>systemQuiet834&&!opted834
function allow834(play){
 manualPause834=!play
 systemQuiet834=reduced.matches
 opted834=!!play&&systemQuiet834
 try{
  if(opted834)localStorage.setItem(key834,'yes')
  else localStorage.removeItem(key834)
 }catch{}
}
const motionNote834=item('span','系統已減少動態效果，按 ▶ 播放','')
motionNote834.setAttribute('role','status')
motionNote834.style.cssText='position:absolute;bottom:46px;left:50%;transform:translateX(-50%);z-index:3;pointer-events:none;font-size:12px;line-height:1.5;white-space:nowrap;background:#102133e8;color:#fff2d9;border:1px solid #f2c98270;border-radius:7px;padding:4px 10px'
motionNote834.hidden=!quiet834();cast.append(motionNote834)
function hint834(){
 motionNote834.hidden=!quiet834()||cast.hidden
 if(quiet834()){
  const control=$('#pause')
  if(control)control.title='播放動畫並讓努努自主巡掃'
 }
}

// Reconcile after a host resumes even if Chromium skipped the media event.
// The existing frame loop also runs when paused. No extra timer or scene.
function syncMotion834(){
 const flag=reduced.matches
 if(systemQuiet834===flag)return
 systemQuiet834=flag
 opted834=false
 try{opted834=flag&&!manualPause834&&localStorage.getItem(key834)==='yes'}catch{}
 bot834.last=-1
 if(quiet834())clearTrips()
 api.system834?.(quiet834()||manualPause834)
 hint834()
}
function checkMotion834(now){
 if(now<nextMedia834||document.hidden)return
 nextMedia834=now+400
 syncMotion834()
 const last=clockSky834
 if(last&&last!==day834()&&clockStop!=null)api.requestFrame?.()
}
 const actions={
  dispatch:[0,2,'派工','工單'],audit:[2,3,'獨立審查','成果'],
  brief:[0,1,'交接準備','摘要'],check:[1,3,'交接核對','清單'],
  done:[3,0,'交接完成','回執'],clarify:[1,0,'交接補充','疑問']
 }
 const short=i=>names82[i].slice(0,2)
 const ribbon=item('div','','move832')
 const flag=item('b'),detail=item('span'),progress=item('i')
 ribbon.append(flag,detail,progress);ribbon.hidden=true;cast.append(ribbon)
 const badge=item('div','','role832');badge.hidden=true;cast.append(badge)
 const compassDot=item('em','','moving832');compassDot.hidden=true;rose.append(compassDot)
 const workTags=['派工桌','聯絡站','開發桌','審查桌']
 
 const front=[.33,-.37,.423,-.305]
 const lensPos=[[8.25,3.89,2.32],[8.17,3.64,2.30],[8.35,4.17,2.26],[8.13,3.88,2.30]]
 let current=null,pose=null,queue=[],seq=0,queuedRelay='',doneKeys=new Set()
 let clockStop=null,pickTime=-1
 const travelAllowed=()=>!document.hidden&&!cast.hidden&&!document.querySelector('main')?.classList.contains('solo')&&clockStop==null&&!quiet834()
 function dispatch(rows){
  if(!Array.isArray(rows))return
  const latest=new Set()
  for(const row of rows){
   if(!Number.isInteger(row.seq)||row.seq<=seq)continue
   seq=row.seq
   if(!['dispatch','audit'].includes(row.kind)||latest.has(row.kind))continue
   latest.add(row.kind)
   request(row.kind,'',row.batch)
  }
 }
 function handoff(phase,key=''){
  if(!key)return
  if(key!==queuedRelay){
   queuedRelay=key;doneKeys.clear()
   queue=queue.filter(x=>!x.key)
   if(current?.key&&current.key!==key)end()
  }
  if(phase==='cancelled'){
   queue=queue.filter(x=>x.key!==key)
   if(current?.key===key&&!current.cancelled){
    current.cancelled=true;current.cancelTransfer=pose.transfer;current.cancelScale=pose.show
    // Reverse the outgoing route, and retain the original manager.
    const age=Math.max(0,((clockStop??performance.now())-current.start)/1000)
    if(age<=0&&dodge834?.park===true)dodge834.park="hold"
    current.cancelTime=Math.max(age,current.end-age)
    if(age<current.end/2)current.start=(clockStop??performance.now())-(current.end-age)*1000
   }
   doneKeys.add('stop');return
  }
  if(!['brief','clarify','check','done'].includes(phase)||doneKeys.has(phase)||doneKeys.has('stop'))return
  doneKeys.add(phase)
  if(phase==='done'){
   queue=queue.filter(x=>x.key!==key)
   doneKeys.add('stop')
  }
  request(phase,key)
 }
 function request(kind,key='',batch='',demo=false){
  if(!Object.prototype.hasOwnProperty.call(actions,kind)||(!demo&&!travelAllowed()))return false
  if(!demo&&[current,...queue].some(x=>x&&x.kind===kind&&x.key===key&&(!batch||x.batch===batch)))return false
  if(queue.length>=4)queue.shift()
  const job={kind,key,batch}
  if(current){queue.push(job);return true}
  begin(job);return true
 }
 function begin(job){
  chase834.hidden=true
 
  const [from,to,title,parcel]=actions[job.kind],start=performance.now()
  const path=route(from,to),row=delivery834(from,to)
  const walk=Math.max(3.48,row.path.length/3.85+.36)
  const wait=reserve834(row)
  current={...job,from,to,title,parcel,start:start+wait*1000,path,walk,row,wait,end:walk*2+3.22}
  ribbon.hidden=false
  flag.textContent=title
  ribbon.style.setProperty('--from',seats[from].ink)
  ribbon.style.setProperty('--to',seats[to].ink)
  cast.classList.add('onTour832')
  pose=sample(current,0)
  api.requestFrame?.()
 }
 function end(){
  if(current)recover834()
  current=null;pose=null;ribbon.hidden=compassDot.hidden=true
  cast.classList.remove('onTour832')
  if(focus>=0)pickTime=performance.now()
 }
 function pause(value){
  hint834()
  if((clockStop!=null)===!!value)return
  bot834.last=-1
 
  if(value&&clockStop==null)clockStop=performance.now()
  if(!value&&clockStop!=null){
   const delta=performance.now()-clockStop
   if(current)current.start+=delta
   if(pickTime>=0)pickTime+=delta
   clockStop=null
  }
 }
 function tick(){
  cleanTick834()
  if(!current)return
  let clock=((clockStop??performance.now())-current.start)/1000
  if(dodge834?.park===true)giveWay834(Math.max(0,clock+current.wait))
  let t=Math.max(0,clock)
  if(t>=current.end){
   end()
   if(queue.length){begin(queue.shift());clock=-current.wait;t=0}else return
  }
  pose=sample(current,t)
  if(clock<0&&focus<0&&!bot834.follow)pose.phase="努努讓路"
  const {from,to,title,parcel,end:duration,cancelled}=current
  const desc=short(from)+' → '+short(to)+'　'+(cancelled?'收回文件':pose.phase==='交付'?'遞交'+parcel:pose.phase)
  if(detail.textContent!==desc)detail.textContent=desc
  if(cancelled)flag.textContent='取消交接'
  progress.style.transform='scaleX('+clamp(t/duration)+')'
  compassDot.hidden=false
  compassDot.style.cssText='background:'+seats[from].ink+';left:'+(50+33*pose.x/R)+'%;top:'+(50+33*pose.z/R)+'%'
 }
 function manual(){pickTime=-1}
 // Cleaning can move the robot, never select the office camera.
 function active(i){return i>=0||bot834.follow}
 function teamJob834(){return focus<0&&!bot834.follow?pose:null}
 function demo(kind){
  queue=[];end()
  if(!kind){api.requestFrame?.();return}
  if(clockStop!=null)pause(false)
  if(kind==="relay"){for(const part of ["brief","check","done"])request(part,"","",true);return}
  request(kind,'','',true)
 }
 function clearTrips(){queue=[];end();api.requestFrame?.()}
 document.addEventListener('visibilitychange',()=>{
  bot834.last=-1
  if(document.hidden)clearTrips()
  else api.requestFrame?.()
 })
 reduced.addEventListener?.('change',syncMotion834)
 // Routes stay outside the tabletop footprints. Arc-length parameterization
 // keeps the gait continuous even on the tight turns at either end.
 function route(from,to){
  const a=seats[from],b=seats[to]
  const opposite=Math.abs(from-to)===2
  const sign=opposite?1:Math.sign(-sin(b.yaw-a.yaw))
  const local=(s,t)=>{let p=a.point(sign*s,0,t);return [p[0],p[2]]}
  const points=opposite?
   [[0,0],[1.08,-.38],[2.52,-.41],[3.35,.23],[3.38,2.23],[3.21,3.49],[2.28,5.22],[1.98,R],[2.28,8.31],[3.18,10.1],[3.48,11.41],[3.46,12.69],[3.04,2*R+.27]]:
   [[0,0],[1.16,-.34],[2.71,-.26],[4.78,.24],[6.12,1.21],[6.83,2.61],[R+.27,R-3.04]]
  const pts=points.map(([s,t])=>local(s,t))
  const line=[],lengths=[]
  let length=0,prev
  for(let j=0;j<pts.length-1;j++){
   const A=pts[Math.max(0,j-1)],B=pts[j],C=pts[j+1],D=pts[Math.min(j+2,pts.length-1)]
   for(let k=j?1:0;k<=24;k++){
    const t=k/24
    const p=B.map((v,l)=>v+.5*((C[l]-A[l])*t+(2*A[l]-5*v+4*C[l]-D[l])*t*t+(3*v-3*C[l]+D[l]-A[l])*t*t*t))
    if(prev)length+=Math.hypot(p[0]-prev[0],p[1]-prev[1])
    lengths.push(length);line.push(p);prev=p
   }
  }
  function at(d){
   d=Math.min(length,Math.max(0,d))
   let lo=0,hi=line.length-1
   while(hi-lo>1){let mid=(lo+hi)>>1;if(lengths[mid]<d)lo=mid;else hi=mid}
   const u=(d-lengths[lo])/(lengths[hi]-lengths[lo])
   return [tween(line[lo][0],line[hi][0],u),tween(line[lo][1],line[hi][1],u)]
  }
  return {sign,length,at,opposite}
 }
 function sample(job,t){
  const {from,to,walk,end:duration,path,cancelled}=job
  const a=seats[from],b=seats[to],out=.72,arrive=out+walk,depart=duration-arrive
  const v=Math.min(t,duration-t),stay=t-arrive,back=t>duration/2
  const rise=ramp(v/.65),step=clamp((v-out)/walk),edge=.12
  const q=step<edge?step*step/(2*edge*(1-edge)):step>1-edge?1-(1-step)**2/(2*edge*(1-edge)):(step-edge*.5)/(1-edge)
  const speed=clamp(Math.min(step,1-step)/edge)
  const reach=ramp((stay+.24)/.84)*(1-ramp((t-depart+.23)/.65))
  const retract=cancelled?ramp((t-job.cancelTime)/.5):0
  const transfer=cancelled?job.cancelTransfer*(1-retract):ramp((stay-.49)/.83)
  const d=q*path.length
  const [x,z]=path.at(d),[x0,z0]=path.at(d-.33),[x1,z1]=path.at(d+.33)
  const approach=atan2(x1-x0,z1-z0)+(back?PI:0)
  const face=atan2(b.x-x,b.z-z),front=turn(a.yaw,approach,ramp((v-.11)/.84))
  const close=ramp((v-arrive+.53)/.79)
  const yaw=turn(front,face,close)-path.sign*.26*close
  const recipient=turn(b.yaw,atan2(x-b.x,z-b.z),ramp((v-arrive+.88)/1.12))+path.sign*.19*close
  const gait=(back?2*path.length-d:d)*PI/.92
  const phase=t<out?'起身':t<arrive?'前往桌邊':t<depart?'交付':t<duration-out?'回座途中':'入座'
  const lift=.31*rise+.065*speed*(1-Math.cos(gait*2))
  const state={from,to,x,z,yaw,q,sign:path.sign,opposite:path.opposite,lift,gait,rise,speed,back,close,reach,recipient,transfer,phase,t,
   nod:cancelled?0:Math.sin(ramp((stay-.45)/.98)*PI),hand:Math.sin(gait)*speed,show:ramp((t-.16)/.39)*(cancelled?tween(job.cancelScale,1,retract)*ramp((duration-t-.18)/.4):1-ramp((t-depart-.05)/.85))}
  state.row=deliveryFrame834(job,state)
  return state
 }
 function arm(actor,side){
  const grip=actor.handTargets833?.[side<0?0:1]||null
  const who=actor.body.userData.actor
  if(!pose){
   const q=greeting834(who)
   if(!q)return grip
   if(focus<0&&!bot834.follow)return respond834(actor,side,grip)
   if(side!==bot834.side&&who!==2)return grip
   const t=bot834.beat,scale=actor.body.scale
   const wave=sin(t*[8,5.1,10.3,4.5][who]+side*.56),lift=[.48,.32,.59,.38][who]
   const aim=[side*(1.27+.122*wave)/scale.x,(1.42+lift+.236*wave)/scale.y,.55/scale.z]
   return aim.map((n,k)=>tween(grip?.[k]??[.95*side,1.09,.43][k],n,q))
  }
  if(who!==pose.from&&who!==pose.to)return grip
  const send=who===pose.from,go=send?pose.rise:ramp(pose.close*3)
  if(focus<0&&!bot834.follow)return teamArm834(actor,who,side,grip)
  if(!go)return null
  const {hand,reach,transfer}=pose
  const hold=send?1-ramp(transfer*1.35):ramp(transfer*1.65)
  const extend=Math.max(reach,hold*pose.show)
  const scale=actor.body.scale
  const targetX=side*tween(.91,.34,extend),baseY=send?1.02:1.26
  const targetY=tween(baseY,(send?1.42:1.54)+reach*(send?.054:.215),extend)
  const targetZ=tween(.23+side*hand*.42,.96+.385*reach,extend)
  return [targetX/scale.x,targetY/scale.y,targetZ/scale.z]
 }
 function station(i){
  const a=seats[i]
  if(!pose)return a
  return i===pose.from?{...a,x:pose.x,z:pose.z,yaw:pose.yaw}:i===pose.to?{...a,yaw:pose.recipient}:a
 }
 function paper(){
  if(!pose||pose.show<.002)return null
  const {from,to,reach,transfer,show}=pose
  const src=station(from),dst=station(to)
  const a=1.01+reach*.43,b=1.01+reach*.43
  const x=tween(src.x+sin(src.yaw)*a,dst.x+sin(dst.yaw)*b,transfer)
  const z=tween(src.z+cos(src.yaw)*a,dst.z+cos(dst.yaw)*b,transfer)
  const y=tween(1.56+pose.lift,1.74,transfer)+sin(PI*transfer)*.13
  return {x,y,z,scale:show,yaw:turn(src.yaw,dst.yaw+PI,transfer)-pose.sign*1.11*pose.close,tilt:tween(.13,-.22,transfer)}
 }


 let turnAmount=0,drawStyle=""
 const turnSize=(az,el)=>Math.hypot(atan2(sin(az),cos(az)),(el-.265)*1.65)
 const inPortrait=()=>focus>=0&&mode!==2&&turnAmount<.16
 const canSee=i=>!inPortrait()||focus===i
 const documentHere=()=>!inPortrait()||!!pose&&(focus===pose.from||(pose.to===focus&&pose.close>.07))
 const bot834={time:0,last:-1,x:-1.44,z:.58,yaw:1.32,hold:0,follow:false,laneX:-3.87,laneZ:3.62,laneYaw:1.39,host:-1,side:1,hello:0,beat:0,lean:0,cycle:0}
const chase834=action82('',()=>follow834(true),'noo834')
chase834.title='點我跟拍努努';chase834.setAttribute('aria-label','跟拍吸塵器努努')
const home834=action82('‹　回到正面全景',()=>$('#reset').click(),'home834')
home834.style.cssText='position:absolute;z-index:4;left:10px;top:10px;border:1px solid #95ccdf66;border-radius:8px;background:#0d2036ed;color:#d4f6ff;font-size:13px;padding:8px 13px;cursor:pointer'
chase834.style.cssText='position:absolute;z-index:4;cursor:pointer;padding:0;background:transparent;transform:translate(-50%,-50%);border:0;border-radius:50%'
chase834.hidden=home834.hidden=true
cast.append(chase834,home834)
$('#reset')?.addEventListener('click',()=>{if(bot834.follow)follow834(false)})
function follow834(v){
 if(v&&(focus>=0||pose))return
 bot834.follow=!!v
 home834.hidden=!v
 chase834.hidden=true
 api.redraw?.()
}
function pin834(x,y,width){
 const here=sweepFront834()
 if(here.z<-.88&&benches834.some(n=>Math.abs(here.x-n)<1.05)){chase834.hidden=true;return}
 if(focus>=0||pose||bot834.follow||!Number.isFinite(x+y+width)||x<.03||x>.97||y<.05||y>.985){chase834.hidden=true;return}
 const bounds=$('#stage')
 chase834.hidden=false;chase834.style.left=(x*100)+'%';chase834.style.top=y*bounds.clientHeight+'px'
 chase834.style.width=Math.max(28,width*bounds.clientWidth)+'px'
 chase834.style.height=Math.max(23,width*bounds.clientWidth*.68)+'px'
}
// Local animation only. Distances use the same chair-relative axes as the room.
// One shuffled bag for all renderers, one current polyline, no timer per trip.
const voyage834={bag:[],corners:[],host:-1,side:1,leg:null,age:0,stay:0,count:0,angle:.47,fromAngle:.47}
const roll834=(a,b)=>tween(a,b,Math.random())
const separation834=(a,b)=>Math.hypot(b[0]-a[0],b[1]-a[1])
const place834=(i,x,z)=>{const p=seats[i].point(x,0,z);return [p[0],p[2]]}
const barriers834=[]
for(const s of seats){
 // Table apron, seat and shelving. Coordinates cover all four rotated desks.
 for(const [x,z,w,d] of [[0,1.49,2.12,.97],[0,-.23,1.39,.81],[0,-4.65,11.4,1.40]]){
  const [u,v]=place834(s.i,x,z)
  barriers834.push(s.i%2?[u,v,d,w]:[u,v,w,d])
 }
}
function clear834(a,b,pad=1.025,blocks=barriers834){
 for(const [x,z,w,d] of blocks){
  let lo=0,hi=1
  for(let k=0;k<2;k++){
   const y=a[k]-(k?z:x),r=(k?d:w)+pad,v=b[k]-a[k]
   if(Math.abs(v)<1e-7){
    if(Math.abs(y)>r){hi=-1;break}
   }else{
    const m=(-r-y)/v,n=(r-y)/v
    lo=Math.max(lo,Math.min(m,n));hi=Math.min(hi,Math.max(m,n))
   }
  }
  if(hi>=lo)return false
 }
 return true
}
const crossings834=[[0,0]]
for(const x of [-1,1])for(const z of [-1,1]){
 for(const [u,v] of [[2.84,2.84],[3.83,3.83],[7.25,7.25],[3.74,8.91],[8.91,3.74],[8.83,8.83]]){
  crossings834.push([x*u,z*v])
 }
}
const corridors834=crossings834.map(a=>crossings834.map(b=>clear834(a,b)?separation834(a,b):Infinity))
function passage834(a,b){
 if(clear834(a,b))return [b]
 const nodes=crossings834,dist=nodes.map(p=>clear834(a,p)?separation834(a,p):Infinity)
 const parent=nodes.map(()=>-1),seen=new Set()
 let tip=-1,best=Infinity
 while(seen.size<nodes.length){
  let j=-1,low=best
  for(let k=0;k<nodes.length;k++)if(!seen.has(k)&&dist[k]<low){j=k;low=dist[k]}
  if(j<0)break
  seen.add(j)
  if(clear834(nodes[j],b)){
   const cost=low+separation834(nodes[j],b)
   if(cost<best){best=cost;tip=j}
  }
  for(let k=0;k<nodes.length;k++){
   const cost=low+corridors834[j][k]
   if(cost<dist[k]){dist[k]=cost;parent[k]=j}
  }
 }
 if(tip<0)return null
 const out=[b]
 while(tip!==-1){out.unshift(nodes[tip]);tip=parent[tip]}
 return out
}
function curve834(points,safe=clear834){
 // Check each trimmed turn before adding it. A narrow aisle keeps its corner.
 const line=[points[0]],arc=[0]
 let length=0
 function append(p){
  const m=separation834(line[line.length-1],p)
  if(m<1e-6)return
  length+=m;line.push(p);arc.push(length)
 }
 for(let i=1;i<points.length-1;i++){
  const o=points[i],l=points[i-1],r=points[i+1]
  const d0=separation834(o,l),d1=separation834(o,r),d=Math.min(1.21,d0*.43,d1*.43)
  if(d<.001){append(o);continue}
  const p=o.map((v,k)=>tween(v,l[k],d/d0)),q=o.map((v,k)=>tween(v,r[k],d/d1))
  const curve=[p]
  for(let j=1;j<=12;j++){
   const t=j/12
   curve.push(o.map((v,k)=>tween(tween(p[k],v,t),tween(v,q[k],t),t)))
  }
  if(curve.every((a,k)=>!k||safe(curve[k-1],a)))curve.forEach(append)
  else append(o)
 }
 append(points[points.length-1])
 function at(distance){
  const m=length*clamp(distance/length)
  let i=1
  while(i<arc.length-1&&arc[i]<m)i++
  const t=(m-arc[i-1])/(arc[i]-arc[i-1])
  return line[i-1].map((v,k)=>tween(v,line[i][k],t))
 }
 return {at,length}
}
// The four-seat view is a second furniture layout. Each visit has one host,
// greeting clock and position along its route, irrespective of renderer.
// All team renderers share four seats, five walkways and the same clock.
// Coordinates are in scene units. Positive z is toward the viewer.
// Civil time belongs to this computer. Cache the interpolated palette and
// repaint the existing sky canvases at most once per local minute.
const skies834=[
 [0,0,"夜晚","101b4b 364782 a575a1 384270 202c54 ffe5a8 8895db e0e6ff"],
 [5,0,"夜晚","162550 504f91 b774a3 444278 2e305e ffe5b0 989ae3 e2e4ff"],
 [6.25,.46,"清晨","7464b6 f3a8a0 ffdf9b b57494 7e567a fff3bc ffd9c2 fff3ee"],
 [8,1,"白天","368bd2 7ecbfb e0f9ff 70abcf 45769b fffacc ffffff f3fbff"],
 [16.5,1,"白天","3388d1 80c6f0 ffeacc 81aecb 427496 fff2ae fff6ec fffbfa"],
 [18,.38,"黃昏","664998 f08377 ffce81 b46176 6a466f ffe598 ffc6ac ffe6d8"],
 [19.5,0,"夜晚","171b4c 414a8a b37898 3b426c 242b51 ffe5a8 939bdf e0e6ff"],
 [24,0,"夜晚","101b4b 364782 a575a1 384270 202c54 ffe5a8 8895db e0e6ff"]
].map(([h,lum,name,v])=>({h,lum,name,c:v.split(" ").map(n=>[0,2,4].map(i=>parseInt(n.slice(i,i+2),16)))}))
let sampleTime834=null,clockSky834=null
function previewTime834(value){
 const n=Number(value)
 sampleTime834=value!==''&&value!=null&&n>=0&&n<24?n:null
 clockSky834=null
}
const color834=(a,b,t)=>'#'+a.map((v,i)=>Math.round(tween(v,b[i],t)).toString(16).padStart(2,'0')).join('')
function day834(){
 const d=new Date(),minute=sampleTime834===null?d.getHours()*60+d.getMinutes():Math.round(sampleTime834*60)
 if(clockSky834?.minute===minute)return clockSky834
 const h=minute/60,index=skies834.findIndex(v=>h<v.h)
 const a=skies834[index-1],b=skies834[index],blend=ramp((h-a.h)/(b.h-a.h))
 const [top,mid,low,far,near,sun,cloud,light]=a.c.map((v,i)=>color834(v,b.c[i],blend))
 const lum=tween(a.lum,b.lum,blend),stars=1-ramp(lum/.43),orb=ramp((lum-.014)/.28)
 const path=clamp((h-5)/14.5)
 const name=h<5||h>=19.5?"夜晚":h<8?"清晨":h<16.5?"白天":"黃昏"
 const key=minute
 return clockSky834={key,minute,h,name,lum,top,mid,low,near,far,sun,cloud,light,stars,orb,path}
}
function paintWindow834(mat,style){
 const tex=mat?.map,canvas=tex?.image
 if(!canvas?.getContext)return
 const sky=day834(),key=style+'-'+sky.key
 if(tex.userData.day834===key)return
 const ctx=canvas.getContext("2d"),W=canvas.width,H=canvas.height,ratio=W/H
 const w=1000,h=w/ratio,q=style==="toon"
 let seed=42763
 function rand(){seed=(Math.imul(seed,1664525)+1013904223)>>>0;return seed/4294967296}
 function circle(x,y,r,c){ctx.fillStyle=c;ctx.beginPath();ctx.arc(x,y,r,0,2*PI);ctx.fill()}
 ctx.save();ctx.setTransform(W/w,0,0,H/h,0,0)
 const grad=ctx.createLinearGradient(0,0,0,h*.86)
 grad.addColorStop(0,sky.top);grad.addColorStop(.56,sky.mid);grad.addColorStop(1,sky.low)
 ctx.fillStyle=grad;ctx.fillRect(0,0,w,h)
 ctx.globalAlpha=sky.stars
 for(let i=0;i<192;i++){
  const x=rand()*w,y=rand()*h*.69,size=.38+rand()**4*2.32
  circle(x,y,size,"#fff7d5")
  if(i%12===0){ctx.fillRect(x-.5,y-5,1,10);ctx.fillRect(x-4,y-.5,8,1)}
 }
 const noon=sin(PI*sky.path),rise=q?ramp((noon-.4)/.6):0
 const px=w*(.372+.262*sky.path+.054*rise),py=h*(q?Math.max(.41,.49-.22*noon):.49-.22*noon),rad=h*(q?.086:.088)
 function glow(x,y,a,r){
  const g=ctx.createRadialGradient(x,y,r*.32,x,y,r*3.5)
  g.addColorStop(0,sky.sun);g.addColorStop(1,sky.sun+"00")
  ctx.globalAlpha=a;ctx.fillStyle=g;ctx.fillRect(x-r*4,y-r*4,r*8,r*8)
 }
 glow(px,py,.65*sky.orb,rad);ctx.globalAlpha=sky.orb
 circle(px,py,rad,sky.sun)
 const mx=w*(q?.561:.528),my=h*(q?.413:.307)
 glow(mx,my,.23*sky.stars,rad);ctx.globalAlpha=sky.stars
 ctx.beginPath()
 ctx.arc(mx,my,rad,.08*PI,1.435*PI)
 ctx.bezierCurveTo(mx-.76*rad,my-.014*rad,mx+.30*rad,my+.75*rad,mx+.969*rad,my+.25*rad)
 ctx.closePath();ctx.fillStyle="#fff3b7";ctx.fill()
 for(let j=0;j<14;j++){
  const x=rand()*w,y=(.045+.55*rand())*h,r=7+rand()*20
  ctx.save();ctx.translate(x,y);ctx.scale(1,q?.68:.37)
  ctx.globalAlpha=(.14+.39*sky.lum)*(q?1:.78)
  ctx.fillStyle=sky.cloud;ctx.beginPath()
  for(let i=-2;i<=2;i++){
   const rr=r*(1.54-.42*Math.abs(i))
   ctx.moveTo(i*r*1.1+rr,0);ctx.arc(i*r*1.1,0,rr,0,PI,true)
  }
  ctx.fill();ctx.restore()
 }
 ctx.globalAlpha=1
 if(q){
  for(let n=0;n<3;n++){
   const clr=n===0?sky.far:n===1?sky.near:sky.top
   ctx.fillStyle=clr;ctx.beginPath();ctx.moveTo(-10,h)
   for(let x=-10;x<=w+10;x+=1)ctx.lineTo(x,h*(.55+.13*n+.085*sin(x*.017+n*2)+.054*cos(x*.034-n)))
   ctx.lineTo(w+10,h);ctx.fill()
   for(let j=0;j<40;j++){const x=rand()*w;circle(x,h*(.55+.13*n+.085*sin(x*.017+n*2)+.054*cos(x*.034-n)),3+rand()*8,clr)}
  }
  for(let n=0;n<9;n++){
   const x=42+n*116,y=h*(.66+.11*rand())
   ctx.fillStyle=sky.cloud;ctx.fillRect(x-14,y,28,26)
   ctx.fillStyle=sky.near;ctx.beginPath();ctx.moveTo(x-20,y+1);ctx.lineTo(x,y-17);ctx.lineTo(x+20,y+1);ctx.fill()
   ctx.fillStyle=sky.sun;ctx.fillRect(x-5,y+7,10,10)
  }
 }else for(let n=0;n<2;n++){
  for(let x=-3;x<w;){
   const wide=23+rand()*48,y=h*(.396+.22*n+.277*rand())
   ctx.fillStyle=n?sky.near:sky.far
   ctx.fillRect(x,y,wide,h-y);ctx.fillRect(x+wide*.23,y-10,wide*.47,11)
   if(rand()>.62){ctx.fillRect(x+wide*.41,y-33,2,32);circle(x+wide*.41,y-33,2,"#f9a48e")}
   ctx.fillStyle="#ffffff18";ctx.fillRect(x,y,wide*.18,h-y)
   for(let i=x+7;i<x+wide-6;i+=9)for(let j=y+9;j<h;j+=13){
    ctx.globalAlpha=(.28+.71*rand())*(1-sky.lum*.41)
    ctx.fillStyle=rand()<.23?sky.sun:sky.cloud
    if(rand()>.42)ctx.fillRect(i,j,3,6)
   }
   ctx.globalAlpha=1;x+=wide+2
  }
 }
 ctx.restore()
 tex.userData.day834=key
 tex.needsUpdate=true
}
function pixelSky834(c,w,base,xShift){
 const s=day834(),b=Math.round(base)
 const r=(x,y,ww,h,k)=>{c.fillStyle=k;c.fillRect(Math.round(x),Math.round(y),ww,h)}
 const gradient=c.createLinearGradient(0,0,0,b);gradient.addColorStop(0,s.top);gradient.addColorStop(.58,s.mid);gradient.addColorStop(1,s.low)
 c.save()
 for(let y=0;y<b+20;y+=4)r(0,y,w,4,gradient)
 c.globalAlpha=s.stars
 for(let n=0;n<81;n++){const x=(n*97+n*n*13)%w,y=(n*89+5)%Math.max(8,b-9);r(x,y,1,1,"#fff7cb");if(n%11===1){r(x-1,y,3,1,s.sun);r(x,y-1,1,3,s.sun)}}
 const mx=w*.48+xShift,px=w*(.38+.24*s.path)+xShift
 for(let j=-7;j<=7;j++)for(let i=-7;i<=7;i++){
  if(i*i+j*j>49)continue
  c.globalAlpha=s.stars
  if((i-3)**2+(j+3)**2>43)r(mx+i,b*.28+j,1,1,"#fff1ac")
  c.globalAlpha=s.orb;r(px+i,b*(.42-.222*sin(PI*s.path))+j,1,1,s.sun)
 }
 c.globalAlpha=.24+.5*s.lum
 for(let x=-16;x<w+12;x+=61){
  const y=b*.37+10*cos(x*.98);r(x,y,28,2,s.cloud);r(x+4,y-2,17,2,s.cloud);r(x+9,y-4,8,2,s.cloud)
 }
 c.globalAlpha=1
 for(let n=0;n<2;n++)for(let a=-7;a<w/9+8;a++){
  const x=a*9+(n+1)*xShift+(n?5:0),y=b+n*8-Math.floor(17*(.5+.49*cos(a*5.007+n*1.1))),ink=n?s.near:s.far
  r(x,y,10,b+22-y,ink);r(x+1,y-2,5,2,ink)
  if(a%4===0){r(x+3,y-6,1,5,ink);r(x+3,y-7,1,1,"#ff9479")}
  for(let i=1;i<9;i+=3)for(let j=y+2;j<b+12;j+=4)if(cos(j*2+x+i)>.07)r(x+i,j,1,2,n?s.sun:s.cloud)
 }
 c.restore()
}
const benches834=[-7.35,-2.45,2.45,7.35]
const lanes834=[-9.8,-4.9,0,4.9,9.8]
const gates834=[-9.8,-4.9,4.9,9.8]
const aisles834=[
 ...benches834.map(x=>[x,1.52,1.422,.85]),
 ...benches834.map(x=>[x,-.38,.956,.728]),
 [0,-5.1,13,1.955],[-12,0,1.18,8],[12,0,1.18,8]
]
const fits834=(a,b,r=.81)=>clear834(a,b,r,aisles834)
function tableTrip834(b,v){
 const points=[[b.laneX,b.laneZ]],gate=gates834[v.host],start=v.count?gates834[b.host]:0
 const back=-2.121-.142*Math.random(),front=3.61+.33*Math.random()
 const finish=gate+Math.sign(benches834[v.host]-gate)*(.047+.071*Math.random())
 const stopZ=-.24+Math.random()*.415
 function add(x,z){if(separation834(points[points.length-1],[x,z])>.01)points.push([x,z])}
 if(!v.count){
  add(0,front);add(0,back);add(gate,back)
 }else{
  const first=v.count%2?front:back,second=first===front?back:front
  add(start,first)
  if(v.duration>13.9||Math.abs(start-gate)<6){
   const mid=(start+gate)/2
   const eligible=lanes834.filter(x=>x!==gate&&x!==start)
   const via=eligible.sort((x,y)=>Math.abs(mid-x)-Math.abs(mid-y))[0]
   add(via,first);add(via,second);add(gate,second)
  }else add(gate,first)
 }
 add(finish,stopZ)
 v.table=curve834(points,fits834)
 v.duration=Math.max(v.duration,v.table.length/2.85+.69)
}
// The sending chair slides back before its owner steps sideways. Walk through
// the front aisle and approach the recipient from the side, then retrace it.
function delivery834(from,to){
 const src=benches834[from],dst=benches834[to],dir=Math.sign(dst-src)
 let exit=src+dir*2.45,gate=dst-dir*2.45
 if(Math.abs(exit-gate)<.1){
  if(from===0||from===3)gate=dst+dir*2.45
  else exit=src-dir*2.45
 }
 const side=Math.sign(dst-gate)
 const points=[[src,-.20],[exit,-.20],[exit,4.07],[gate,4.07],[gate,.07]]
 const obstacles=aisles834.filter(([x,z])=>x!==src||z>0)
 const path=curve834(points,(a,b)=>clear834(a,b,.685,obstacles))
 const samples=[]
 for(let d=0;d<path.length;d+=.14)samples.push(path.at(d))
 samples.push(path.at(path.length))
 return {src,dst,exit,gate,side,path,samples}
}
function deliveryFrame834(job,p){
 const {side,dst,src,path,gate}=job.row
 const dist=p.q*path.length
 const [pos,z]=path.at(dist),a=path.at(dist-.26),b=path.at(dist+.26)
 const bearing=atan2(b[0]-a[0],b[1]-a[1])
 const stepOut=ramp((Math.min(p.t,job.end-p.t)-.24)/.58)
 const face=ramp((dist-path.length+1.36)/1.36)
 const space=ramp((dist-path.length+.92)/.92)
 const x=pos-side*.217*space,receiver=dst+side*.145*space
 const head=p.back?bearing+PI:bearing
 const yaw=turn(0,turn(head,side*1.235,face),stepOut)

 const gait=(p.back?2*path.length-dist:dist)*PI/.92
 const sway=p.speed*sin(gait),rise=p.rise
 const lift=.43*rise+.08*p.speed*(1-cos(gait*2))
 const take=face*side
 const recv=-take*1.04
 // Move the folder between contact points rather than across the room.
 const fwd=.932+.32*p.reach,dy=1.54+lift
 const fx=tween(x+sin(yaw)*fwd,receiver+sin(recv)*1.27,p.transfer)
 const fz=tween(z+cos(yaw)*fwd,-.17+cos(recv)*1.07,p.transfer)
 const fy=tween(dy,1.75,p.transfer)+.18*sin(PI*p.transfer)
 return {x,z,yaw,face,recv,side,rise,lift,sway,gait,fx,fy,fz,src,dst:receiver,gate}
}
// A small visibility graph for moving to a nearby passing spot and rejoining
// the interrupted patrol. Search only at a job boundary, never per frame.
const laybys834=lanes834.flatMap(x=>[[x,-2.21],[x,3.79]])
let dodge834=null
function clearRoute834(start,goals){
 const nodes=[start,...laybys834,...goals]
 const count=nodes.length,dist=nodes.map(()=>Infinity),prev=nodes.map(()=>-1),seen=new Set()
 dist[0]=0
 while(seen.size<count){
  let i=-1,best=Infinity
  for(let k=0;k<count;k++)if(!seen.has(k)&&dist[k]<best){i=k;best=dist[k]}
  if(i<0)break
  if(i>laybys834.length){
   const points=[]
   for(let k=i;k!==-1;k=prev[k])points.unshift(nodes[k])
   return curve834(points,fits834)
  }
  seen.add(i)
  for(let k=1;k<count;k++){
   if(seen.has(k))continue
   const cost=best+separation834(nodes[i],nodes[k])
   if(cost<dist[k]&&fits834(nodes[i],nodes[k])){prev[k]=i;dist[k]=cost}
  }
 }
 return null
}
function reserve834(row){
 const b=sweepFront834(),start=[b.x,b.z]
 const gap=p=>row.samples.reduce((a,s)=>Math.min(a,separation834(s,p)),Infinity)
 const risk=gap(start)<2.64||separation834(start,[row.src,-1.22])<1.65
 if(!risk){if(dodge834)dodge834.park="hold";return 0}
 const stops=[...laybys834]
 for(const x of benches834)stops.push([x,3.67])
 for(const x of lanes834)stops.push([x,.04])
 const safe=stops.filter(p=>gap(p)>2.44&&separation834(p,[row.src,-1.22])>1.96&&separation834(start,p)>1.27)
 const path=clearRoute834(start,safe)
 if(!path||path.length<.02)return 0
 const duration=.34+path.length/3.38,to=path.at(path.length)
 const look=atan2(row.gate-to[0],.1-to[1])
 dodge834={x:b.x,z:b.z,yaw:b.yaw,base:b.yaw,path,duration,look,age:0,time:b.time,park:true}
 return duration
}
function recover834(){
 if(!dodge834)return
 const {x,z,yaw,time}=dodge834
 const path=clearRoute834([x,z],[[bot834.laneX,bot834.laneZ]])
 dodge834=path&&path.length>.012?{x,z,yaw,base:yaw,path,duration:.32+path.length/3.14,look:bot834.laneYaw,age:0,time,park:false}:null
}
function giveWay834(elapsed){
 const u=dodge834
 if(!u||u.park==="hold")return
 const t=Math.min(u.duration,elapsed),fade=Math.min(.32,u.duration*.36),left=u.duration-t
 const m=t<fade?t*t/(2*fade):left<fade?u.duration-fade-left*left/(2*fade):t-fade/2
 const d=u.path.length*clamp(m/(u.duration-fade))
 const [x,z]=u.path.at(d),pa=u.path.at(d-.10),pb=u.path.at(d+.22)
 const yaw=atan2(pb[0]-pa[0],pb[1]-pa[1])
 u.age=t;u.x=x;u.z=z;u.yaw=turn(turn(u.base,yaw,ramp(t/fade)),u.look,ramp(1-left/fade))
 if(!u.park&&left<=0)dodge834=null
}

function teamActor834(actor,i){
 const p=teamJob834(),seat=actor.seat,a=actor.body
 seat.position.z=-.1;seat.rotation.y=0
 if(!p||i!==p.from&&i!==p.to)return
 const send=i===p.from,h=p.row,head=actor.head
 if(send){
  seat.position.z-=.69*ramp(h.rise*1.17)
  seat.rotation.y=.14*Math.sign(h.src-h.gate)*h.rise
  a.position.set(h.x,h.lift,h.z)
  a.rotation.set(0,h.yaw,.043*h.sway,'YXZ')
  const sy=a.scale.y*cos(a.rotation.z),sx=a.scale.x*sin(a.rotation.z)
  for(const [j,leg] of actor.legs.entries()){
   const s=j?1:-1,march=s*h.sway,angle=tween(-.61,.557*march,h.rise)
   const stretch=tween(1,sy<.81?1.86:1.49,h.rise)
   leg.rotation.x=angle;leg.scale.y=stretch
   const sole=Math.hypot(.36*sx,.22*sy*stretch*cos(angle),.478*sy*sin(angle))
   const lift=.163*p.speed*Math.max(0,-cos(h.gait)*s)
   const planted=(.011+lift+sole-a.position.y-leg.position.x*sx)/sy+.49*stretch*cos(angle)+.078*sin(angle)
   leg.position.y=tween(.753,planted,h.rise)
  }
  head.rotation.y=tween(head.rotation.y,.042*h.sway-.15*sin(h.yaw)*(1-h.face),h.rise)
  head.rotation.z=.021*h.sway
  head.rotation.x=.053+.089*p.nod
 }else{
  a.position.x=h.dst;a.position.z=-.17
  a.rotation.y=h.recv
  seat.rotation.y=h.recv*.63
  head.rotation.y=tween(head.rotation.y,h.recv*.21,h.face)
  head.rotation.x+=.244*p.nod
  head.rotation.z*=1-h.face
 }
 if(p.nod>.41){actor.smile.visible=false;actor.happy.visible=true}
 if(send||h.face>.04){
  for(const prop of [actor.casefile,actor.phone,actor.lens,actor.stamp])prop.visible=false
  if(actor.handTargets833)actor.handTargets833.fill(null)
 }
}
function teamArm834(actor,i,side,grip){
 const p=teamJob834(),h=p.row
 const send=i===p.from
 if(!send&&!h.face)return grip
 const scale=actor.body.scale,facing=send?h.yaw:h.recv
 const reach=send?1-ramp((p.transfer-.35)/.65):ramp((p.transfer+.27)/.62)
 // Both hands meet at the folder as its ownership changes.
 const hold=Math.max(reach*p.show,p.reach*(.94-.32*Math.abs(1-2*p.transfer)))
 const x=send?h.x:h.dst,z=send?h.z:-.17
 const deltaX=h.fx-x,deltaZ=h.fz-z
 const forward=deltaX*sin(facing)+deltaZ*cos(facing)
 const lateral=deltaX*cos(facing)-deltaZ*sin(facing)
 const idle=[.959*side,send?.97:1.28,send?.238+side*h.sway*.464:.64]
 const goal=[lateral+side*.358,h.fy-(send?h.lift:0)-.087,Math.max(.61,Math.min(1.32,forward))]
 return [tween(idle[0],goal[0],hold)/scale.x,tween(idle[1],goal[1],hold)/scale.y,tween(idle[2],goal[2],hold)/scale.z]
}

function walkFloor834(b,v,u,left,dt){
 const path=v.table,d=path.length*u
 const [x,z]=path.at(d),a=path.at(d-.22),c=path.at(d+.39)
 const heading=atan2(c[0]-a[0],c[1]-a[1])
 const face=Math.sign(benches834[v.host]-x)*(1.49+.094*b.hello*sin(b.beat*4.64))
 const aim=turn(heading,face,ramp((1.00-left)/.86))
 const yaw=turn(b.laneYaw,aim,1-Math.exp(-10.5*dt))
 b.laneYaw+=Math.max(-5.4*dt,Math.min(5.4*dt,yaw-b.laneYaw))
 b.laneX=x;b.laneZ=z
}
function sweepFront834(){
 const b=bot834
 if(dodge834){
  const u=dodge834
  return {x:u.x,z:u.z,yaw:u.yaw,time:u.time+u.age,hello:0,beat:0,hold:1,host:b.host,cycle:b.cycle,yielding:true}
 }
 return {x:b.laneX,z:b.laneZ,yaw:b.laneYaw,time:b.time,hello:pose?0:b.hello,
  beat:b.beat,hold:b.hold,host:b.host,cycle:b.cycle}
}
function teamWave834(i){
 if(focus>=0||bot834.follow||pose||dodge834||i<0||i!==bot834.host)return null
 const level=bot834.hello
 if(level<=0)return null
 const side=Math.sign(bot834.laneX-benches834[i])
 const beat=bot834.beat
 return {side,level,beat,bob:sin(beat*[6.15,5.45,8.35,4.7][i]),lift:sin(beat*[8.8,6.2,9.4,5.8][i]+.24)}
}
function respond834(actor,side,grip){
 const i=actor.body.userData.actor,vis=teamWave834(i)
 if(!vis)return grip
 const {level:q,side:h,bob,lift,beat}=vis,scale=actor.body.scale
 if(side===-1){
  const head=actor.head.rotation
  head.y=tween(head.y,h*(.53+.06*bob),q)
  head.x=tween(head.x,.224+[.07,.14,.058,.092][i]*bob,q)
  head.z=tween(head.z,h*(i===3?.24:.073)*cos(beat*3.3),q)
  if(i===2)actor.body.position.y+=.092*q*(1+bob)
  if(q>.45){actor.happy.visible=true;actor.smile.visible=false}
 }
 // A held phone or tool stays in its owner's hand. Use the free side to wave.
 if(grip||i!==2&&side!==h||i===3&&actor.lens.visible)return grip
 return [side*(1.06+.22*q+.115*q*lift)/scale.x,(1.46+.44*q+.224*q*lift)/scale.y,(.97-.43*q)/scale.z]
}


function nextDesk834(b){
 const v=voyage834
 if(!v.bag.length){
  v.bag=[0,1,2,3]
  for(let j=3;j>0;j--){
   const k=Math.floor(roll834(0,j+1))
   ;[v.bag[k],v.bag[j]]=[v.bag[j],v.bag[k]]
  }
  if(v.bag[3]===v.host)[v.bag[3],v.bag[0]]=[v.bag[0],v.bag[3]]
 }
 const i=v.bag.pop(),side=Math.random()<.5?-1:1
 const goal=place834(i,side*roll834(4.02,4.27),roll834(.62,1.07))
 const pts=[[b.x,b.z]]
 function via(p){
  const last=pts[pts.length-1]
  if(separation834(last,p)<.12||!clear834(p,p))return
  const path=passage834(last,p)
  if(path)pts.push(...path)
 }
 // Alternate deep corner routes with runs through the carpet, the aisles
 // behind the chairs and the opposite side of the office.
 if(!v.count)via([roll834(1.33,2.35),roll834(-1.9,1.76)])
 else{
  if(!v.corners.length)v.corners=[0,1,2,3]
  const pick=Math.floor(roll834(0,v.corners.length))
  const corner=v.count%3===1?v.corners.splice(pick,1)[0]:Math.floor(roll834(0,4))
  const sx=corner%2?-1:1,sz=corner<2?-1:1
  if(v.count%3===1){
   via([sx*roll834(6.3,8.49),sz*roll834(6.34,8.48)])
   via([sx*roll834(3.74,4.65),sz*roll834(8.84,8.934)])
  }else if(v.count%3===2){
   const dir=Math.floor(roll834(0,4))
   via(place834(dir,side*roll834(3.58,4.81),-2.16))
   via(place834(dir,-side*roll834(3.56,4.64),-2.16))
  }else{
   via([sx*roll834(3.69,5.7),sz*roll834(3.68,5.7)])
  }
  via([roll834(-2.38,2.38),roll834(-2.46,2.46)])
  if(Math.random()<.51)via(place834(i,side*roll834(5.5,7.16),roll834(.7,2.74)))
 }
 via(goal)
 v.leg=curve834(pts)
 v.duration=Math.max(v.count?8.7:5.45,v.leg.length/roll834(2.05,2.82))
 v.stay=roll834(3.3,4.32);v.age=0;v.side=side;v.host=i
 tableTrip834(b,v)
 v.fromAngle=v.angle
 v.targetAngle=turn(v.angle,seats[i].yaw-side*.127,1)
 if(!v.count)v.angle=v.fromAngle=v.targetAngle
 v.count++
 b.host=i;b.side=side;b.cycle=v.count
}
function steer834(b,dt){
 const v=voyage834
 if(!v.leg||v.age>=v.duration+v.stay)nextDesk834(b)
 v.age+=dt
 // Arc-length speed with a short acceleration and coast into each stop.
 const a=Math.min(v.age,v.duration),fade=.69,left=v.duration-a
 const m=a<fade?a*a/(2*fade):left<fade?v.duration-fade-left*left/(2*fade):a-fade*.5
 const d=Math.min(v.leg.length,v.leg.length*m/(v.duration-fade))
 const [x,z]=v.leg.at(d),[nx,nz]=v.leg.at(d+.35)
 const t=v.age-v.duration,until=v.stay-t
 const towards=seats[v.host].yaw-v.side*1.285
 const heading=turn(left<.01?towards:atan2(nx-x,nz-z),towards,ramp((.86-left)/.83))
 const hello=ramp((t+.18)/.66)*ramp((until-.32)/.82)
 const beat=Math.max(0,t)
 b.x=x;b.z=z;b.yaw=turn(b.yaw,heading+.115*hello*sin(beat*5.65),1-Math.exp(-9*dt))
 b.hello=hello;b.beat=beat;b.lean=ramp((t+2.86)/2.76)*ramp(until/1.45)
 v.angle=turn(v.fromAngle,v.targetAngle,ramp((v.age-.72)/Math.min(v.duration-3.1,7.9)))
 walkFloor834(b,v,clamp(d/v.leg.length),left,dt)
}
function cleanTick834(){
 const b=bot834,now=performance.now()
 if(!travelAllowed()){
  b.last=-1
  return
 }
 const gap=b.last<0?0:Math.max(0,(now-b.last)/1000)
 // Never replay an entire stall in one frame after a busy/hidden tab.
 const dt=Math.min(.18,gap)
 b.last=now
 if(!dt)return
 if(pose){
  b.hold=1
  return
 }
 if(dodge834){giveWay834(dodge834.age+dt);return}
 b.hold=0
 const steps=Math.max(1,Math.ceil(dt*30))
 for(let i=0;i<steps;i++){
  b.time+=dt/steps
  steer834(b,dt/steps)
 }
}
function greeting834(i){
 if(pose||dodge834||!bot834.hello||bot834.host!==i||!peek834())return 0
 return bot834.hello
}
function sweep834(shared){
 if(shared)return sweepFront834()
 const b=bot834
 if(pose&&!b.follow){
  const a=seats[pose.from].yaw,shift=pose.opposite?-1.28:0
  return {...b,x:shift*cos(a),z:-shift*sin(a),yaw:a+.68,hello:0,hold:1}
 }
 return b
}
function patrolCamera834(theta,elev,zoom,aspect){
 const b=bot834,v=voyage834,q=b.lean||0,i=v.host<0?0:v.host,s=seats[i]
 const corner=s.point(v.side*2.01,2.182,.95)
 const target=[tween(b.x,corner[0],q),tween(.82,corner[1],q),tween(b.z,corner[2],q)]
 // Pull the camera out just before the desk, so the cleaner and the
 // responding worker are both in frame. A hand-selected portrait has priority.
 const angle=v.angle+theta
 let tilt=tween(.87,.375,q)+(elev-.198)*.83
 // Lift the view when the cleaner passes behind a chair or a monitor.
 // This is a shared camera calculation, including the software pixel renderer.
 for(const s of seats){
  const x=s.x-b.x,z=s.z-b.z,front=x*sin(angle)+z*cos(angle)
  if(front<=0||front>=5.2)continue
  const side=Math.abs(x*cos(angle)-z*sin(angle))
  const clear=ramp((2.75-side)/1.22)*ramp(front/1.36)*ramp((5.2-front)/1.3)
  const high=Math.min(1.28,atan2(4.47,front-.57))
  tilt=tween(tilt,Math.max(tilt,high),clear*(1-q))
 }
 const shift=Math.min(1.26,Math.max(.81,zoom))
 const span=tween(Math.max(5.52,8.7/aspect),Math.max(6.55,9.26/aspect),q)/shift
 const radius=29*cos(tilt)
 const eye=[target[0]+sin(angle)*radius,target[1]+29*sin(tilt),target[2]+cos(angle)*radius]
 return {eye,look:target,span,fov:0}
}
function helloMark834(g,i){
 const ink=seats[i].ink
 g.fillStyle='#13263b';g.beginPath();g.roundRect(3,2,58,49,16);g.fill()
 g.strokeStyle=ink;g.lineWidth=3;g.stroke()
 g.beginPath();g.moveTo(23,49);g.lineTo(32,60);g.lineTo(41,49);g.fill()
 g.fillStyle=ink;g.strokeStyle=ink;g.lineWidth=5;g.lineCap='round';g.lineJoin='round'
 g.beginPath()
 if(i===0){g.moveTo(18,26);g.lineTo(27,36);g.lineTo(45,17);g.stroke()}
 if(i===1){g.lineWidth=3;g.roundRect(14,15,36,24,4);g.moveTo(15,17);g.lineTo(32,29);g.lineTo(49,17);g.stroke()}
 if(i===2){g.moveTo(32,41);g.bezierCurveTo(-7,17,25,4,32,21);g.bezierCurveTo(39,4,71,17,32,41);g.fill()}
 if(i===3){
  for(const [x,y,r] of [[28,28,15],[44,17,6]]){
   g.moveTo(x,y-r);g.lineTo(x+4,y-4);g.lineTo(x+r,y);g.lineTo(x+4,y+4)
   g.lineTo(x,y+r);g.lineTo(x-4,y+4);g.lineTo(x-r,y);g.lineTo(x-4,y-4);g.closePath()
  }
  g.fill()
 }
}
function notice834(){
 const b=bot834
 if(!greeting834(b.host)||b.hello<.06)return null
 const sign=seats[b.host],s=Math.max(0,b.beat-.18)
 const pos=sign.point(b.side*(3.61-.32*sin(s*1.7)),2.33+.19*sin(s*4.4),1.17)
 return {i:b.host,p:pos,size:b.hello*(1.08+.083*sin(s*6))}
}
function peek834(){return focus<0||!inPortrait()}
const cart834=document.createElement('canvas')
cart834.width=64;cart834.height=44
const pen834=cart834.getContext('2d')
const smallMark834=document.createElement('canvas')
smallMark834.width=smallMark834.height=64
const smallPen834=smallMark834.getContext('2d')
function teamPixel834(context,w,h,layer,eye,unit){
 const b=sweepFront834(),behind=b.z<-.88
 if(layer!==(behind?0:1))return
 const side=sin(b.yaw),rear=cos(b.yaw)<-.61
 const size=Math.round(Math.min(46,Math.max(28,unit*2.28))),height=Math.round(size*44/64)
 const cx=Math.round(w/2+b.x*unit),feet=eye+31+Math.round(b.z*8.18)
 const x=cx-Math.round(size*(Math.abs(side)<.39?.5:side>=0?.364:.636)),y=feet-height
 pen834.clearRect(0,0,64,44);dust834(pen834,b.time,side,rear,b.hello)
 context.save();context.imageSmoothingEnabled=false
 context.fillStyle='#241f39a8'
 context.fillRect(cx-12,feet-3,24,4)
 context.fillRect(cx-9,feet+1,18,1)
 context.drawImage(cart834,x,y,size,height)
 if(b.hello>.075){
  const n=Math.round(size*.49*b.hello)
  if(n>0){
   smallPen834.clearRect(0,0,64,64);helloMark834(smallPen834,b.host)
   context.drawImage(smallMark834,cx-Math.round(n*.5),y-n-1+Math.round(Math.sin(b.beat*5)),n,n)
  }
 }
 context.restore()
 pin834(cx/w,(y+height*.5)/h,size*.8/w)
}

// Canvas textures are built once on the existing GPU renderer. World positions
// are in metres so the counter trim meets the wood even when the camera turns.
function roomArt834(q){
 function canvas(w,h,paint){
  const m=q(w,h,(c,x,y)=>{
   let seed=89605
   const rand=()=>((seed=(1664525*seed+1013904223)>>>0)/4294967296)
   const rect=(x,y,w,h,color)=>{c.fillStyle=color;c.fillRect(x,y,w,h)}
   const grad=(x,y,x1,y1,stops)=>{let g=c.createLinearGradient(x,y,x1,y1);stops.forEach(([v,col])=>g.addColorStop(v,col));return g}
   const spot=(a,b,w,h,col,edge='#00000000')=>{
    c.save();c.translate(a,b);c.scale(w,h)
    const g=c.createRadialGradient(0,0,0,0,0,1);g.addColorStop(0,col);g.addColorStop(1,edge)
    rect(-1,-1,2,2,g);c.restore()
   }
   const line=(pts,col,width)=>{
    c.beginPath();c.moveTo(...pts[0]);for(const pt of pts.slice(1))c.lineTo(...pt)
    c.lineWidth=width;c.strokeStyle=col;c.stroke()
   }
   paint({c,x,y,rect,grad,spot,rand,line})
  })
  m.transparent=false;m.depthWrite=true;m.map.anisotropy=4
  return m
 }
 function wood(hub){
  const res=hub?1536:1728,m=hub?24:27,depth=hub?24:18,offset=hub?12:4.5,scale=res/m
  return canvas(res,depth*scale,({c,rect,grad,spot,rand,line})=>{
   c.scale(scale,scale);c.translate(m/2,offset)
   rect(-m/2,-offset,m,depth,'#713f35')
   // Slanted, book-matched oak with fine swept grain and bevels.
   const stride=hub?1.28:1.46,interval=hub?.56:.835
   const tones=['#b87751','#c88c60','#cb8854','#c18358','#b77a53','#c88e62','#d0925d','#b97a53']
   for(let i=-11;i<11;i++){
    const slope=i%2===0?.64:-.64
    c.save();c.translate(i*stride,i%2===0?0:stride*.64)
    c.transform(1,slope,0,1,0,0)
    const band=stride-.012
    for(let j=Math.floor((-offset-1)/interval)-1;j<=(depth-offset+1)/interval;j++){
     const y=j*interval
     rect(.006,y+.012,band,interval-.019,tones[Math.floor(rand()*tones.length)])
     rect(.009,y+.012,band-.01,interval-.023,grad(0,y,stride,y+interval,[[0,'#ffdd953f'],[.51,'#ffcc6605'],[1,'#5a26172b']]))
     rect(.012,y+.018,band-.017,.016,'#ffe4ad88')
     rect(.012,y+.018,.017,interval-.04,'#ffe0a240')
     rect(stride-.024,y+.012,.018,interval-.026,'#431d243d')
     for(let k=0;k<(hub?9:13);k++){
      const x=.028+rand()*.24,cy=y+.054+rand()*(interval-.108)
      const len=.26+rand()*(stride-x-.32)
      c.beginPath();c.moveTo(x,cy)
      c.bezierCurveTo(x+.4*len,cy+.08*rand(),x+.59*len,cy-.1*rand(),x+len,cy+.02*rand())
      c.lineWidth=.006+rand()*.018;c.strokeStyle=k%3?'#54281a26':'#ffe0a045';c.stroke()
     }
    }
    c.restore()
   }
   if(hub){
    for(let i=0;i<4;i++){
     c.rotate(PI/2)
     rect(-12,-12,24,3.8,grad(0,-11.62,0,-8.2,[[0,'#291c37d9'],[.5,'#30183055'],[1,'#31183500']]))
     spot(0,-8,6,5,'#ffd0856b')
     spot(0,-5.48,3.3,2.14,'#3817289e')
     spot(-7.8,-10.35,2.54,2.12,'#241729ad')
     spot(8,-10.25,3.55,2.64,'#241729a0')
    }
    // Woven round rug, radial compass and hand-stitched outer border.
    const circle=(r,col)=>{c.beginPath();c.arc(0,0,r,0,2*PI);c.fillStyle=col;c.fill()}
    c.shadowColor='#321926c2';c.shadowBlur=16;c.shadowOffsetY=6;circle(4.18,'#4e3031')
    c.shadowBlur=0;c.shadowOffsetY=0;c.shadowColor='transparent'
    for(const [r,k] of [[4.16,'#dab080'],[4.12,'#205561'],[4.01,'#e2b57e'],[3.986,'#286876'],[3.69,'#205160'],[3.65,'#cea875'],[3.627,'#2c7279'],[3.49,'#1e5866'],[3.46,'#2e737b'],[2.46,'#265f68'],[2.41,'#368189'],[2.374,'#23636f'],[1.36,'#347d82'],[1.31,'#d6b07a'],[1.28,'#1d5061']])circle(r,k)
    for(let j=0;j<80;j++){
     c.rotate(PI/40)
     line([[-.109,3.82],[0,3.946],[.109,3.82],[0,3.72],[-.109,3.82]],j%2?'#91bcac':'#eec38b',.027)
     if(j%5===0){
      c.fillStyle=j%10?'#67a69e':'#f7d299'
      c.beginPath();c.moveTo(0,3.31);c.lineTo(-.094,3.042);c.lineTo(0,2.76);c.lineTo(.094,3.042);c.fill()
     }
     if(j%10===0){
      const len=j%20?1.08:2.12
      for(let s of [1,-1]){
       c.beginPath();c.moveTo(0,0);c.lineTo(.249*s,.224);c.lineTo(0,len);c.closePath()
       c.fillStyle=j%20?s<0?'#5a9390':'#8dc2b3':s>0?'#f3ca8b':'#c28f5f';c.fill()
      }
     }
    }
    circle(.245,'#1d4859');circle(.166,'#edc899')
    c.save();c.beginPath();c.arc(0,0,4.17,0,2*PI);c.clip()
    for(let j=-268;j<268;j+=2){rect(-4.2,j/64,8.4,.012,'#fff5d91a');rect(j/64,-4.2,.011,8.4,'#07112e20')}
    spot(-.7,-2,5.6,4.9,'#ffd49827')
    c.restore()
   }else{
    rect(-13.5,-4.5,27,18,grad(0,-4.48,0,9.7,[[0,'#301d2afc'],[.056,'#49272ac0'],[.18,'#63323b3c'],[.42,'#f6b16705'],[1,'#36213889']]))
    for(const x of [-4.8,4.8])spot(x,3.65,4.75,3.66,'#ffda825a')
    for(const x of benches834)spot(x,1.31,1.97,1.57,'#2f1a22ac')
    spot(0,4.91,5.8,3.2,'#657fbe44')
    for(const x of [-11.4,11.4])spot(x,1.67,1.39,1.37,'#3e213dac')
    rect(-13.5,-4.5,27,18,grad(-10,0,10,0,[[0,'#26183088'],[.36,'#5d384504'],[.66,'#5d384500'],[1,'#291a3288']]))
   }
  })
 }
 function wall(hub){
  return canvas(1728,hub?864:576,({c,rect,grad,spot,rand,line})=>{
   const w=hub?20:27,h=hub?10:9,u=1728/w
   c.translate(864,h*u);c.scale(u,-u)
   rect(-w/2,0,w,h,grad(0,0,0,h,[[0,'#243541'],[.32,'#33566a'],[.59,'#1f364d'],[1,'#0e1b31']]))
   const gap=hub?.64:.47
   for(let j=0;j<27;j++)for(let n=-31;n<=30;n++){
    const x=gap*(n+(j%2)/2),y=j*gap*.67
    c.beginPath();c.moveTo(x-gap*.49,y-.064)
    c.bezierCurveTo(x-.098,y+.006,x-.119,y+.14,x,y+.216)
    c.bezierCurveTo(x+.119,y+.14,x+.098,y+.006,x+gap*.49,y-.064)
    c.strokeStyle='#89a59e40';c.lineWidth=.013;c.stroke()
    rect(x-.013,y+.064,.026,.04,'#e2c69b70')
   }
   for(let k=0;k<1250;k++)rect(rand()*w-w/2,0,.006,h,k%4?'#0a172404':'#bad7ae0a')
   const low=hub?1.8:1.3
   rect(-w/2,0,w,low,'#243441')
   for(let k=-19;k<19;k++){
    rect(k*.83+.015,.09,.8,low-.14,'#345067')
    rect(k*.83+.078,.165,.684,low-.32,'#253b51')
    rect(k*.83+.105,.19,.63,low-.37,'#2b4659')
   }
   for(const y of [.063,low]){
    rect(-w/2,y-.065,w,.144,'#714134');rect(-w/2,y+.05,w,.045,'#deb379')
   }
   for(const s of [-1,1]){
    if(!hub){
     for(const k of [4.16,6.62,8.94,11.26]){
      const x=k*s
      spot(x,3,.55,5,'#18202ee0')
      rect(x-.147,0,.294,h,grad(x-.15,0,x+.15,0,[[0,'#332834'],[.16,'#906044'],[.29,'#d68f5f'],[.38,'#a36048'],[.8,'#734135'],[1,'#482728']]))
      rect(x-.022,0,.025,h,'#fada8e88')
     }
    }
    const x=s*(hub?6.4:5.38)
    const y=hub?5.01:3.21
    spot(x,y,hub?4:2.08,hub?4.2:2.12,'#ffba5e78')
    spot(x,y-1.05,1.9,.27,'#090f2a82')
    if(!hub)spot(x,1.93,1.34,.48,'#ffb95680')
    spot(s*(hub?3.5:3.44),hub?5.8:3.13,1.5,2.37,'#ffda7942')
   }
  })
 }
 return {wood,wall}
}
function lounge834({stage,group,P,A,F,V,b,q,plant,plane,bake}){
 const decor=roomArt834(q),h=group(stage)
 const floor=plane(h,0,-.009,4.5,27,18,decor.wood(false))
 floor.rotation.x=-pitch
 plane(h,0,4.5,-4.425,27,9,decor.wall(false))
 for(const s of [-1,1]){
  for(const x of [4.025,6.658])P(h,s*x,3.09,-3.724,.024,4.19,.032,b('#f4c384'))
  const x=7.79*s
  P(h,x,3.152,-4.27,1.72,2.01,.1,'#513341',.056)
  P(h,x,3.152,-4.197,1.644,1.942,.09,'#d39859',.04)
  P(h,x,3.152,-4.148,1.53,1.82,.044,'#ffe2b0')
  const poster=q(176,204,(c,w,h)=>{
   c.fillStyle=s<0?'#47838a':'#756086';c.fillRect(0,0,w,h)
   c.fillStyle='#ffe096';c.beginPath();c.arc(82,75,37,0,PI*2);c.fill()
   for(let i=0;i<3;i++){
    c.fillStyle=['#dfa56a','#428181','#204858'][i]
    for(let j=0;j<w;j++)c.fillRect(j,105+i*36+sin(j*.033+i*2)*21,1,110)
   }
  })
  plane(h,x,3.152,-4.121,1.367,1.625,poster)
  P(h,x,1.88,-3.91,1.82,.14,.73,'#af724c',.042)
  plant(h,x+.44*s,1.97,-3.79,1.28)
  plant(h,s*11.56,0,1.84,1.93)
  for(let i=0;i<5;i++){
   const height=.42+.08*((i+1)%3),bx=s*(7.11+.16*i)
   P(h,bx,1.94+height/2,-3.81,.151,height,.37,['#d76c59','#7795a7','#eecc85','#608c87','#be805b'][i],.01)
   P(h,bx,2.05,-3.62,.128,.026,.013,'#f2dcad')
  }
  // Trailing leaves join the shelf to the timber panel at each end.
  const a=s*6.21
  for(let j=0;j<2;j++){
   let ox=a+j*s*.18
   V(h,[[ox,2.48,-3.81],[ox+.093*s,2.48,-3.38],[ox+.14*s,2.26,-3.331],[ox+.073*s,1.72+j*.3,-3.316]],.018,'#4c8465')
   for(let k=0;k<6-j*2;k++){
    const l=k%2?1:-1
    const leaf=A(h,ox+.12*s+.068*l,2.36-k*.145,-3.292,.078,.142,.045,['#589c70','#4d8a6c','#7fba6f'][k%3])
    leaf.rotation.z=l*.69
   }
  }
 }
 bake(h)
}
function cleaner834({stage,group,P,A,D,bake,vec,shade,q,plane}){
 const root=group(stage),car=group(root),tank=group(car),eyes=group(car)
 const dark='#1b2232',blue='#247bb3',edge='#235887',rim='#80d6eb',white='#ffeede'
 function wheel(g,x,y,z,r,h,c,axis='z'){
  const shape=D(g,x,y,z,r,r,h,c)
  if(axis==='z')shape.rotation.x=Math.PI/2
  if(axis==='x')shape.rotation.z=Math.PI/2
  return shape
 }
 P(root,0,.143,0,1.11,.19,1.52,dark,.09)
 P(root,0,.281,0,1.082,.235,1.497,blue,.108)
 P(root,0,.357,-.01,1.002,.215,1.395,edge,.095)
 P(tank,0,.85,-.02,1.03,1.053,1.31,blue,.35)
 wheel(tank,0,.86,-.684,.406,.062,edge)
 wheel(tank,0,.86,-.73,.305,.041,dark)
 for(let i=-2;i<=2;i++)P(tank,0,.86+i*.087,-.754,.45-Math.abs(i)*.04,.025,.024,rim)
 wheel(tank,0,.86,.573,.475,.138,blue)
 wheel(tank,0,.85,.650,.397,.086,edge)
 wheel(tank,0,.868,.673,.362,.063,blue)
 wheel(tank,0,.879,.757,.217,.143,dark)
 wheel(tank,0,.879,.821,.168,.05,'#677586')
 P(tank,0,.508,.68,.19,.094,.045,'#b0d8e5',.02)
 for(const s of [-1,1]){
  P(tank,s*.512,.902,-.107,.065,.396,.467,'#d9edee',.03)
  for(let j=0;j<6;j++)P(tank,s*.546,.79+j*.045,-.106,.014,.021,.306,'#4e7184')
  P(tank,s*.511,.713,.284,.063,.054,.308,edge,.014)
  P(tank,s*.45,1.161,.048,.033,.048,.407,rim,.013).rotation.z=s*.38
  for(const j of [-1,1]){
   wheel(root,s*.499,.146,j*.461,.134,.106,dark,'x')
   wheel(root,s*.557,.146,j*.461,.077,.024,'#53677d','x')
   wheel(root,s*.573,.146,j*.461,.036,.024,'#91c5d4','x')
  }
  P(tank,s*.442,1.17,-.69,.07,.41,.074,dark,.033).rotation.x=-.6
 }
 P(tank,0,1.334,-.797,.89,.079,.09,dark,.035)
 P(tank,0,1.382,.094,.32,.10,.346,dark,.039)
 for(let j=-5;j<=5;j++)for(let k=0;k<2;k++){
  const tuft=P(tank,k*.11-.056,1.49-.013*(j%2),.1+j*.026,.055,.147+.026*Math.cos(j*2),.026,dark,.009)
  tuft.rotation.x=(j-2)*.044
 }
 const irises=[]
 for(const s of [-1,1]){
  const eye=group(eyes,s*.178,0,.012)
  A(eye,0,0,0,.207,.213,.166,dark)
  A(eye,0,.004,.058,.181,.186,.16,white)
  const pupil=group(eye)
  A(pupil,0,0,0,.048,.061,.025,'#111826')
  A(pupil,-.011,.027,.022,.015,.016,.008,'#ffffff')
  irises.push([eye,pupil,s])
 }
 const foot=group(root)
 wheel(foot,0,.092,0,.244,.112,dark,'y')
 wheel(foot,0,.153,0,.212,.079,blue,'y')
 wheel(foot,0,.193,0,.168,.034,edge,'y')
 for(let i=0;i<18;i++)P(foot,.192*Math.sin(i*Math.PI/9),.037,.192*Math.cos(i*Math.PI/9),.046,.056,.041,'#37384a')
 const hose=[],guide=vec(0,1,0),tangent=vec(0,0,1)
 for(let j=0;j<19;j++){
  const d=j%2?.144:.156
  hose.push(D(root,0,0,0,d,d,1,j%2?'#3b4253':'#767c8b'))
 }
 const crumbs=[]
 for(let j=0;j<4;j++)crumbs.push(A(root,0,0,0,.044,.045,.043,j%2?'#ffffff':'#ffe1a5'))
 const shadow=shade(root,0,.012,0,1.93,2.5)
 const footShadow=shade(root,0,.019,0,.76,.78)
 const emotes=seats.map(({i})=>q(64,64,g=>helloMark834(g,i)))
 const flag=plane(root,0,2.3,0,1,1,emotes[0])
 flag.visible=false
 bake(tank);bake(foot)
 function set(state,style,small){
  const toon=style==='toon',t=state.time,y=state.yaw
  root.visible=true;root.position.set(state.x,0,state.z);root.rotation.y=y;root.scale.setScalar(small?.77:.934)
  const hi=state.hello||0,bop=.5-.5*cos((state.beat||0)*6.64)
  flag.visible=small&&hi>.015
  if(flag.visible){
   flag.material=emotes[state.host]
   flag.rotation.y=-y;flag.position.y=2.37+.09*bop;flag.scale.setScalar(hi*(1.17+.10*bop))
  }
  const bob=.018*sin(t*8.3)+hi*.049*bop,look=.052*sin(t*3.15)
  tank.rotation.x=-.068*hi*bop
  const up=hi*(.29+.45*bop)
  car.position.y=bob;car.scale.set(toon?1.08:1,toon?.96:1,toon?.93:1)
  eyes.scale.setScalar(toon?1.33:1);eyes.position.set(0,toon?1.35:1.292,toon?.604:.53)
  const blink=1-.917*Math.max(0,1-Math.abs(t%4.3-3.52)/.116)
  for(const [eye,pupil,s] of irises){
   eye.scale.y=blink;pupil.scale.x=toon?1.39:1;pupil.scale.y=toon?1.43:1
   pupil.position.set(look-s*.014,-.029+.024*Math.sin(t*2.1)+.094*hi,.211)
  }
  let dx=.258*sin(t*3.21)+hi*.216*sin(t*7.4),dz=1.598+.087*cos(4.11*t)-.19*hi
  // Retract the cleaning head when it approaches furniture. Account for
  // the entire nozzle rather than just the centre of the wheels.
  {
   const a=[state.x,state.z],width=small?.77:.934
   for(let j=0;j<8;j++){
    const tip=[a[0]+width*(dx*cos(y)+dz*sin(y)),a[1]+width*(dz*cos(y)-dx*sin(y))]
    if(small?fits834(a,tip,.215):clear834(a,tip,.295))break
    dx*=.75;dz=Math.max(.77,dz-.134)
   }
  }
  const y0=.88*car.scale.y+bob,z0=.825*car.scale.z
  let px=0,py=y0,pz=z0
  for(let j=0;j<hose.length;j++){
   const u=(j+1)/hose.length,v=1-u
   const x=dx*u*u*(3-2*u),y=y0+(.24+up-y0)*(1.04*u*u-.04*u),z=z0+(dz-z0)*(1-v*v)
   const part=hose[j]
   part.position.set((x+px)*.5,(y+py)*.5,(z+pz)*.5)
   tangent.set(x-px,y-py,z-pz)
   part.scale.y=tangent.length()+.025
   part.quaternion.setFromUnitVectors(guide,tangent.normalize())
   px=x;py=y;pz=z
  }
  foot.position.set(dx,up,dz);footShadow.position.set(dx,.019,dz)
  footShadow.scale.setScalar(1-.28*up)
  for(let j=0;j<crumbs.length;j++){
   const mote=crumbs[j],v=(t*1.24+j*.243)%1
   mote.position.set(dx+.32*(1-v)*Math.sin(3*j+t),.077+.118*Math.sin(v*Math.PI),dz+.21+.491*(1-v))
   mote.scale.setScalar((.024+.014*(j%2))*Math.sin(v*Math.PI))
   mote.visible=state.hold<.87&&hi<.18&&dz>1.38
  }
 }
 return {root,set}
}
function side834(ctx,i,left,time,travel=false,walk=null){
 ctx.save()
 if(left){ctx.translate(80,0);ctx.scale(-1,1)}
 const col=[['#364328','#5c812f','#93bf37','#cdea4b','#f4ff93'],['#412266','#6b3bad','#9358da','#c58bff','#edc5ff'],['#60183d','#a31742','#e72c4a','#ff5560','#ffafa0'],['#904828','#e48621','#ffbc29','#ffdb42','#fff59b']][i]
 const skin=i?['#bf695d','#f0a875','#ffd49a','#ffe9bb']:['#764036','#ab5d42','#d78558','#f4ac6a']
 const k='#201733',white='#fff9de',dark=i?col[1]:'#25304a',mid=i?col[2]:'#36466b'
 const r=(x,y,w,h,c)=>{ctx.fillStyle=c;ctx.fillRect(Math.round(x),Math.round(y),w,h)}
 function oval(x,y,w,h,c){
  for(let j=-h;j<=h;j++){let a=Math.floor((w+.42)*Math.sqrt(1-(j/(h+.31))**2));r(x-a,y+j,a*2+1,1,c)}
 }
 const line=(x,y,a,b,w,c)=>{
  const len=Math.max(1,Math.abs(a-x),Math.abs(b-y))
  for(let j=0;j<=len;j++)r(x+(a-x)*j/len,y+(b-y)*j/len,w,w,c)
 }
 const faceY=Math.round(Math.sin(time*2.5+i*1.203))
 const swing=Math.round(Math.sin(5*time+i)*1.3)
 if(walk){
  for(const s of [-1,1]){
   const X=40+Math.round(11*s*walk.row.sway),Y=73-Math.round(5*walk.speed*Math.max(0,-s*cos(walk.row.gait)))
   line(36,60,X-4,Y-3,8,k);line(37,61,X-3,Y-2,6,mid)
   oval(X,Y,7,5,k);oval(X,Y,6,4,col[1]);oval(X+1,Y,5,3,col[2]);r(X+1,Y-3,3,1,col[3])
  }
 }else{oval(42,70,8,6,k);oval(42,70,7,5,col[1]);oval(44,71,6,4,col[2]);r(44,68,4,1,col[3])}
 oval(39,59,10,12,k);oval(39,59,9,11,dark);oval(41,58,9,10,mid)
 if(i===0){r(46,50,4,13,white);r(48,53,3,8,'#238898');r(45,54,1,4,'#859ec7')}
 else {r(47,55,4,9,col[0]);r(48,56,3,7,'#91b2ce');r(49,56,2,5,'#e1f8fc')}
 ctx.save();ctx.translate(0,faceY)
 const ant=[[[38,23],[38,8]],[[38,22],[39,15],[36,7],[41,8],[39,15]],[[38,22],[38,16]],[[38,23],[37,13],[41,16],[41,7]]][i]
 for(const [offset,thick,c] of [[-2,5,k],[-1,3,col[2]],[-1,1,col[4]]])
  for(let a=1;a<ant.length;a++)line(ant[a-1][0]+offset,ant[a-1][1]+offset,ant[a][0]+offset,ant[a][1]+offset,thick,c)
 if(i===2){oval(38,12,3,7,k);oval(38,12,2,6,col[2]);r(37,8,1,8,col[3]);r(39,9,1,7,col[1])}
 oval(38,37,17,16,k);oval(38,37,16,15,col[1]);oval(38,36,16,14,col[2])
 oval(38,34,14,12,col[3]);oval(37,37,15,13,col[2])
 r(30,24,8,1,col[4]);r(27,26,4,1,col[4]);r(25,28,2,2,col[3])
 if(!walk||cos(walk.row.yaw)>-.73){
 oval(50,39,7,12,col[0]);oval(51,39,7,11,skin[1]);oval(52,38,6,10,skin[2]);oval(52,36,6,8,skin[3])
 r(56,41,4,2,skin[1]);r(57,40,2,2,skin[2]);r(52,45,5,1,'#713744');r(51,44,2,1,'#713744')
 r(47,42,5,2,i?'#ef8e71':'#b7664d');r(50,32,4,1,skin[1])
 if((Math.floor(time*8)+7*i)%31===1)r(51,39,5,1,k)
 else {oval(53,38,2,4,k);r(53,35,1,2,white);r(52,40,2,1,'#a35849')}
 if(!i){
  r(56,32,2,11,k);r(58,34,1,7,k);r(55,32,1,2,k)
  line(39,35,55,33,2,k);r(47,34,5,1,'#45435c')
  r(53,35,1,2,white);r(55,42,2,2,k)
 }
 }else{oval(53,39,5,7,col[1]);oval(54,39,4,6,col[2])}
 oval(35,39,6,8,col[1]);oval(35,38,5,7,col[3]);oval(36,39,5,7,col[2])
 oval(37,39,3,5,skin[0]);oval(37,39,2,4,skin[1]);r(36,36,1,4,skin[2])
 ctx.restore()
 const px=walk?(walk.show>.06?53+4*walk.reach:39+9*walk.row.sway):travel?48:52,py=walk?(walk.show>.06?51:63):travel?57:59+swing
 line(34,54,px-4,py-4,8,k);line(35,55,px-3,py-3,6,mid)
 if(i===3&&!travel){
  line(52,py,57,py-8,3,k);oval(59,py-11,6,7,k);oval(59,py-11,5,6,col[2]);oval(59,py-11,4,5,'#67bacc');line(57,py-11,59,py-14,1,white)
 }
 oval(px,py,5,5,k);oval(px,py,4,4,col[1]);oval(px,py-1,4,3,col[2]);r(px-2,py-3,4,1,col[4])
 ctx.restore()
}
function dust834(c,t,direction,rear=false,cheer=0){
 c.save()
 if(direction<0){c.translate(64,0);c.scale(-1,1)}
 const ink='#17223a',dark='#23508b',blue='#278ac0',hi='#6fdbef',silver='#cee4e8'
 const rect=(x,y,w,h,k)=>{c.fillStyle=k;c.fillRect(Math.round(x),Math.round(y),w,h)}
 const oval=(x,y,w,h,col)=>{for(let j=-h;j<=h;j++){let a=Math.floor((w+.37)*Math.sqrt(1-(j/(h+.21))**2));rect(x-a,y+j,2*a+1,1,col)}}
 const front=Math.abs(direction)<.39
 const x=front?31:23,face=x+(front?0:9),move=Math.round(Math.sin(t*8)*.56)
 oval(x,38,17,3,'#14233d90')
 rect(x-13,33,27,6,ink);rect(x-14,33,29,4,dark)
 rect(x-13,32,27,4,blue);rect(x-11,32,21,1,hi)
 for(const j of [-9,9]){oval(x+j,37,3,2,ink);rect(x+j-1,37,3,1,'#8398b2')}
 c.save();c.translate(0,move)
 oval(x,22,14,12,ink);rect(x-12,20,25,13,ink)
 oval(x,22,13,11,dark);rect(x-11,21,23,11,dark)
 oval(x,21,12,10,blue);rect(x-10,21,21,9,blue)
 rect(x-9,14,15,2,hi);rect(x-6,12,10,2,hi)
 rect(x-3,6,7,5,ink);for(let i=-2;i<=2;i++)rect(x+i,5+i%2,1,4,ink)
 if(!front||rear){
  const a=rear?x-6:x-9
  rect(a,18,12,10,silver);for(let j=0;j<3;j++)rect(a+2,20+2*j,8,1,dark)
 }
 if(!rear){
  oval(face,23,7,7,dark);oval(face,23,6,6,blue)
  for(const j of [-1,1]){
   const e=face+j*4
   oval(e,13,5,6,ink)
   if(t%4.3<3.43||t%4.3>3.56){
    oval(e,13,4,5,'#fff2d8');rect(e+Math.round(Math.sin(2*t)),13,2,3,ink)
   }else rect(e-3,13,7,1,hi)
  }
 }
 c.restore()
 if(!rear){
  const end=front?x+5+Math.round(4*Math.sin(t*3)):53+Math.round(2*Math.sin(t*3))
  const lift=Math.round(cheer*(10+6*sin(t*6.64)))
  for(let j=0;j<=14;j++){
   const u=j/14,a=face+(end-face)*(1-(1-u)**2),y=24+u*u*(13-lift)
   oval(a,y,3,3,ink);oval(a,y,2,2,j%2?'#656783':'#9298ad')
  }
  oval(end,39-lift,6,3,ink);rect(end-4,37-lift,9,2,blue);rect(end-2,37-lift,4,1,hi)
  rect(end+6+(Math.floor(t*12)%5),35,1,1,'#fff3ae');rect(end+6,38,1,1,'#e3fffe')
 }
 c.restore()
}

function select(n){
 if(n>=0){bot834.follow=false;home834.hidden=true;chase834.hidden=true}
 
  if(n===focus)return
  focus=n;mode=0;turnAmount=0
  pickTime=quiet834()||clockStop!=null?-1:performance.now()
  badge.hidden=true;refresh()
 }
 function lens(index,theta,elev,zoom,aspect){
  const seat=seats[index],tilt=elev-.265
  let eye,look,span=0,fov
  const age=pickTime<0?1:ramp(((clockStop??performance.now())-pickTime)/510)
  turnAmount=turnSize(theta,elev)
  if(mode===0){
   // The camera orbits the person. A drag gradually opens up the room
   // and pulls back over a shoulder. Zoom alone stays a solo shot.
   const pull=ramp((turnAmount-.07)/1.46)
   const [radius,height,target]=lensPos[index]
   const pivot=station(index),moving=pose?.from===index,receiving=pose?.to===index
   const stride=moving?pose.rise:0
   const inward=ramp((turnAmount-.25)/1.75)
   const shoulder=pose?.close*(moving?1:receiving?-1:0)||0
   const base=turn(pivot.yaw,seat.yaw,inward)
   const offset=front[index]*(1-inward*.24)+(1-age)*(index%2?.24:-.24)
   const a=base+theta+offset*(1-Math.abs(shoulder)*(1-inward))-(pose?.sign||1)*shoulder*.52*(1-inward)
   const dist=tween(radius-stride*.24,6.37,pull)+.93*(1-age)
   let high=tween(height+(drawStyle==="toon"?.48:0)+stride*.68,5.94,pull)+tilt*6.5+.85*(1-age)
   const centerY=tween(target+stride*.12,1.82,pull)
   const lead=.15+pull*(1.53+.85*Math.max(0,-cos(theta)))
   const side=(index%2?-.16:.16)*(1-pull)+sin(theta)*.18
   const cx=pivot.x,cz=pivot.z
   eye=[cx+sin(a)*dist,high,cz+cos(a)*dist]
   for(const other of seats){
    if(other.i===index||!canSee(other.i))continue
    const d=Math.hypot(eye[0]-other.x,eye[2]-other.z)
    if(d<2.4)eye[1]=Math.max(eye[1],5.64-.25*d)
   }
   look=[cx+sin(base)*lead+cos(a)*side,centerY,cz+cos(base)*lead-sin(a)*side]
   const closeFov=[34.4,35.3,34.6,35.6][index]+(drawStyle==="toon"?3.6:drawStyle==="pixel"?2.1:0)+stride*5.8+2.3*(1-age)
   fov=Math.max(tween(closeFov,57.5,pull),Math.min(84,(47+44*pull)/aspect))/zoom
  }else if(mode===1){
   const u=ramp((turnAmount-.075)/.62)
   const a=-theta
   eye=seat.point(0,2.74+.12*u,-.18)
   look=seat.point(sin(a)*5,eye[1]-5*tan(elev+.023+.244*(1-u)),-.18+5*cos(a))
   fov=Math.max(tween(47,73,u),Math.min(91,(95+45*u)/aspect))/zoom
  }else{
   const a=.55+theta,tiltUp=.94+tilt*1.63
   const focusX=seat.x*.083,focusZ=seat.z*.083
   eye=[focusX+sin(a)*cos(tiltUp)*27,1.7+sin(tiltUp)*27,focusZ+cos(a)*cos(tiltUp)*27]
   look=[focusX,1.7,focusZ];span=Math.max(16.95,20.5/aspect)/zoom
  }
  return {eye,look,span,fov}
 }

 function camera(index,theta,elev,zoom,aspect){
  let result
  if(index<0&&bot834.follow)result=patrolCamera834(theta,elev,zoom,aspect)
  else result=lens(index,theta,elev,zoom,aspect)
  const {eye,look}=result,heading='rotate('+Math.round(atan2(look[0]-eye[0],eye[2]-look[2])*180/PI)+'deg)'
  if(arrow.style.transform!==heading)arrow.style.transform=heading
  return result
 }

 const anchors=[[[-.28,1.53,1.95],[1.29,1.12,1.42]],[[-1.12,1.34,1.73],[1.26,1.34,1.47]],[[-.79,1.65,1.89],[.81,1.65,1.89]],[[-.46,1.1,1.62],[1.25,1.35,1.4]]]
 function showPins(i,project,held=null){
  if(i<0||(mode===0&&(turnAmount>1.8||pose?.from===i&&pose.rise>.1||pose?.to===i&&pose.close>.1))){window.PM81.hot82(i,[]);badge.hidden=true;return}
  badge.hidden=true
  if(mode===2){
   const a=station(i),pt=project(a.x,4.3,a.z)
   if(pt&&pt.x>.045&&pt.x<.955&&pt.y>.01&&pt.y<.96){
    badge.hidden=false
    if(badge.textContent!==short(i))badge.textContent=short(i)
    badge.style.left=(pt.x*100)+'%'
    badge.style.top=Math.max(36,pt.y*$('#stage').clientHeight-3)+'px'
   }
  }
  const closeItems=[[[-.28,1.606,2.04],[.78,1.68,1.08]],[[.71,1.58,1.13],[-1.05,2.04,.58]],[[-.79,1.60,2.04],[.81,1.60,2.04]],[[-.49,1.53,1.26],[1.07,2.01,1.12]]]
  if(drawStyle==="toon"){
   closeItems[0][1]=[.63,1.4,.9]
   closeItems[1]=[[.65,1.43,1.16],[-1.34,1.92,.64]]
   closeItems[3]=[[-.49,1.53,1.26],[1.14,1.99,1.12]]
  }
  const pts=(mode===0&&turnAmount<.47?closeItems:anchors)[i].map((a,j)=>{if(held&&mode===0&&held[j]?.visible){const p=held[j].matrixWorld.elements;return project(p[12],p[13],p[14])}return project(...seats[i].point(...a))})
  if(mode!==2&&turnAmount<.2)for(const p of pts)if(p&&p.y>1&&p.y<1.16)p.y=.91
  if(pts[0]&&pts[1]&&Math.abs(pts[0].x-pts[1].x)<.05&&Math.abs(pts[0].y-pts[1].y)<.1)pts[1].x+=.057
  window.PM81.hot82(i,pts)
 }
 function make3D({stage,group,P,A,D,F,V,b,q,shadow,plant,mug,bake,plane,vec}){
  const root=group(stage),walls=[],chairs=[],stands=[],lit=b
  const tex=(x,y,fn)=>{const mat=q(x,y,fn);mat.transparent=false;mat.depthWrite=true;return mat}
  const wood='#dc995d',oak='#a05f48',shell='#253d54',cream='#fff2d0',sea='#328e91'
  const palette=['#ef7852','#58839d','#f8c563','#67baa8','#9271ac',cream]
  const art=(w,h,fn)=>tex(w,h,(ctx,w,h)=>{
   const rect=(x,y,W,H,c)=>{ctx.fillStyle=c;ctx.fillRect(x,y,W,H)}
   const circle=(x,y,r,c)=>{ctx.fillStyle=c;ctx.beginPath();ctx.arc(x,y,r,0,2*PI);ctx.fill()}
   fn(ctx,rect,circle,w,h)
  })
  const floor=art(1024,1024,(ctx,rect,circle)=>{
   for(let j=0;j<32;j++)for(let i=-1;i<6;i++){
    const x=i*205+j%3*68,y=j*32
    rect(x,y,205,32,'#915544')
    rect(x+1,y+1,203,30,['#CD8962','#d99166','#d78e60','#e09b70','#dd9266'][(i*3+j*17+10)%5])
    rect(x+3,y+2,199,1,'#f5b78b')
    for(let k=0;k<6;k++)rect(x+8+(k*19+j*17)%88,y+4+4*k,(k*23+j*47)%90+9,1,'#b76f5028')
   }
   for(let [r,c] of [[192,'#915647'],[188,'#205664'],[183,'#f0b970'],[181,'#28616a'],[171,'#39808a'],[164,'#266672'],[116,'#215964'],[111,'#38808b'],[109,'#296976'],[58,'#25606e'],[55,'#d39d60'],[53,'#255d69']])circle(512,512,r,c)
   ctx.translate(512,512)
   for(let n=0;n<32;n++){
    ctx.rotate(PI/16);rect(-1,165,2,13,'#b4ccaf')
    if(n%2)continue
    circle(0,141,3,'#eac48b');if(n%4)continue
    ctx.beginPath();ctx.moveTo(0,-(n%8?32:79));ctx.lineTo(9,-9);ctx.lineTo(0,0);ctx.lineTo(-9,-9);ctx.closePath();ctx.fillStyle=n%8?'#50959a':'#ecc686';ctx.fill()
   }
   circle(0,0,13,'#326672');circle(0,0,7,'#f3c986')
  })
  plane(root,0,-.041,0,23,23,floor).rotation.x=-pitch


  // Distinct landmarks stay attached to the four walls when the user turns.
  function skyline(light){
   return art(1024,512,(ctx,rect,circle)=>{
    const bg=ctx.createLinearGradient(0,0,0,495)
    for(const [n,c] of (light?[[0,'#55afd8'],[.7,'#f7dfb4'],[1,'#f8ad82']]:[[0,'#161e45'],[.57,'#474982'],[.87,'#db8197'],[1,'#ffb78d']]))bg.addColorStop(n,c)
    rect(0,0,1024,512,bg)
    if(!light)for(let k=0;k<100;k++)circle(k*641%1015,12+(k*k*19)%294,k%7?1:2,'#c6e3ff')
    if(light)for(let i=0;i<9;i++){let x=i*577%1013,y=65+i*541%156;for(let j=0;j<4;j++)circle(x+j*19,y+(j%3)*8,15+6*(j%2),'#ffffff44')}
    for(let s=12;s>=0;s--)circle(718,150,46+s*s*.8,s?'#ffdd8b08':'#ffedb2')
    for(let j=0;j<3;j++)for(let i=0;i<20;i++){
     const x=i*54+j*14-21,y=230+j*72+(i*i*43+j*19)%135
     rect(x,y,57,512,light?['#95b0be','#668faf','#42648a'][j]:['#525080','#323e68','#1b304e'][j])
     if(i%4===2)rect(x+29,y-56,3,56,'#475981')
     for(let a=0;a<4;a++)for(let t=0;t<10;t++)if((a+t*i+j*3)%7<3)rect(x+5+a*13,y+8+t*18,6,9,t%3?'#ffdb85af':'#ffbf8177')
    }
   })
  }
  const skies=[skyline(false),skyline(true)]
  const clock=art(192,192,(ctx,rect,circle)=>{
   rect(0,0,192,192,'#2c4456');circle(96,96,90,'#f3c289');circle(96,96,81,cream)
   ctx.translate(96,96)
   for(let i=0;i<12;i++){ctx.rotate(PI/6);rect(-3,61,6,11,shell)}
   ctx.rotate(.42);rect(-3,-65,6,71,shell);ctx.rotate(-1.46);rect(-4,-49,8,54,shell);circle(0,0,7,oak)
  })
  const posters=[1,2,3].map(n=>art(238,192,(ctx,r,c)=>{
   r(0,0,238,192,'#cf9765');r(7,7,224,178,cream)
   r(16,16,206,160,['','#79bfd3','#426593','#db9176'][n]);c(148,70,33,'#ffe298')
   for(let j=0;j<206;j++){
    const h=45+24*cos(j*.034+n)
    r(16+j,176-h,1,h,['','#518583','#756493','#ac6353'][n]);const k=27+15*sin(j*.044)
    r(16+j,176-k,1,k,['','#23696a','#34406c','#803e54'][n])
   }
  }))
  // Two windows flank a planning wall on the west and a server rack on
  // the south. The north skyline and eastern mountain print stay fixed.
  const landmarks=[null,
   art(1024,512,(ctx,r,c)=>{
    r(0,0,1024,512,'#483d64')
    for(let j=0;j<22;j++)for(let k=0;k<48;k++)c(13+22*k,18+22*j,2,'#857598')
    for(let n=0;n<3;n++){
     const x=56+326*n
     r(x,42,244,55,'#322c4d')
     r(x+18,60,26,18,['#dab6fa','#8ee3d8','#f4cc89'][n])
     r(x+62,62,124,12,'#a69abc')
     for(let j=0;j<4-n%2;j++){
      const y=122+j*83
      r(x+3,y+6,231,62,'#322c4e')
      r(x,y,231,62,['#ffe2a0','#b4dfd9','#edc7ff','#fba895'][(n+j*3)%4])
      c(x+25,y+22,7,'#945978')
      r(x+48,y+15,124-16*j,9,'#644967')
      r(x+48,y+34,159-11*j,9,'#866482')
     }
    }
   }),
   art(1024,512,(ctx,r,c)=>{
    r(0,0,1024,512,'#142e40')
    for(let n=0;n<4;n++){
     const x=20+n*252
     r(x,17,227,478,'#2c5060')
     for(let j=0;j<8;j++){
      const y=32+j*57
      r(x+7,y,212,49,'#172e42')
      for(let k=0;k<9;k++)r(x+19+k*12,y+10,6,28,'#3a566e')
      for(let k=0;k<3;k++)c(x+151+k*20,y+23,5,['#64d3bd','#376683','#ffc164','#66e1df'][(j*3+n*7+k)%4])
     }
    }
   }),
   art(1024,512,(ctx,r,c)=>{
    const sky=ctx.createLinearGradient(0,0,0,512)
    sky.addColorStop(0,'#654679');sky.addColorStop(.64,'#fab67b');sky.addColorStop(1,'#f4ce91')
    r(0,0,1024,512,sky);c(276,159,84,'#ffebae')
    for(let j=0;j<4;j++)for(let x=0;x<1024;x++){
     const y=220+j*70+45*cos(x*.011+j*3)+23*sin(x*.027+j*.8)+6*sin(x*.093)
     r(x,y,1,512-y,['#ae6370','#804764','#4d3a55','#263551'][j])
    }
   })]

  const windows=[]
  const arch834=roomArt834(q),sharedWalls=arch834.wall(true)
  const roomOak=plane(root,0,-.017,0,24,24,arch834.wood(true))
  roomOak.rotation.x=-pitch
  const treatments834=[roomOak]
  for(const {yaw,i,dir,ink} of seats){
   const side=group(root,-sin(yaw)*bounds,0,-cos(yaw)*bounds);side.rotation.y=yaw;side.scale.x=bounds/10;walls.push(side)
   P(side,0,5.9,-.125,20.1,12,.22,['#405468','#465477','#30526a','#5b4961'][i])
   treatments834.push(plane(side,0,5,-.004,20,10,sharedWalls))
   P(side,0,.8,.04,20,1.64,.1,oak)
   P(side,0,.106,.177,20,.136,.164,'#673f39',.021)
   P(side,0,.18,.245,20,.022,.075,lit('#dba469'))
   for(const x of [-9.58,-4.91,4.91,9.58]){
    P(side,x,4.59,.055,.194,5.68,.143,'#874c35',.022)
    P(side,x,4.59,.132,.04,5.68,.026,lit('#efbb7c'))
   }
   for(let s=-10;s<10;s++)P(side,s+.5,.8,.099,.82,1.33,.04,'#915448')
   P(side,0,1.64,.14,20,.13,.29,wood)
   P(side,0,7.4,.08,20,.34,.32,wood)
   const frame=group(side,0,4.51,.12)
   P(frame,0,0,0,9.6,5.19,.13,shell)
   windows.push(plane(frame,0,0,.071,9.24,4.91,skies[0]))
   for(let a of (i===0?[-4.72,-1.57,1.57,4.72]:[-4.72,4.72]))P(frame,a,0,.14,.12,5.04,.19,'#202d48')
   if(!i)P(frame,0,-1.22,.16,9.3,.088,.13,'#223555')
   P(side,0,1.97,.28,9.7,.17,.65,wood,.048)
   for(const s of [-1,1]){
    plant(side,s*4.08,2.07,.36,1.19)
    const lamp=group(side,s*3.14,5.47,1.31)
    D(lamp,0,1.32,0,.024,.024,2.46,shell);D(lamp,0,.19,0,.11,.17,.3,oak)
    D(lamp,0,-.12,0,.22,.56,.48,'#f79e49');D(lamp,0,-.37,0,.56,.56,.046,lit('#ffe9a2'))
    A(lamp,0,-.39,0,.18,.15,.18,lit('#ffe8a0'))
   }
   const shelf=group(side,-6.8,0,.55)
   P(shelf,0,2.36,0,3.32,4.76,.78,'#623c3e')
   for(let k=0;k<5;k++){
    P(shelf,0,k*1.14+.15,.35,3.47,.12,.65,wood)
    if(k===4)break
    for(let j=0;j<11;j++){
     const h=.53+((k*7+j*13+i*17)%11)*.037
     P(shelf,-1.39+j*.28,k*1.14+.21+h/2,.44,.247,h,.37,palette[(i+k+j*5)%6])
     P(shelf,-1.39+j*.28,k*1.14+.39,.632,.21,.049,.016,cream)
    }
   }
   plane(side,6.67,4.65,.025,i?2.55:1.86,i?2.05:1.86,i?posters[i-1]:clock)
   P(side,6.86,1.02,.64,3.41,2.03,1.15,'#254559',.07)
   P(side,6.86,2.05,.64,3.58,.16,1.27,wood,.045)
   plant(side,5.83,2.15,.67,1.34);plant(side,7.83,2.15,.59,.88)
   for(let j=0;j<3;j++)for(let k=0;k<2;k++){
    P(side,6.08+k*1.58,.46+j*.6,1.25,1.55,.56,.06,'#47677a')
    P(side,6.08+k*1.58,.59+j*.6,1.31,.35,.061,.085,cream)
   }
   const sign=art(288,80,(ctx,rect)=>{
    rect(0,0,288,80,shell);ctx.fillStyle=ink;ctx.font='bold 42px sans-serif';ctx.textAlign='center'
    ctx.fillText(['N   ·   PLAN','W   ·   MAIL','S   ·   CODE','E   ·   QA'][i],144,54)
   })
   plane(side,0,5.93,.33,2.61,.73,sign)
   plant(side,-5.7,4.77,1,1.04)
  }
  // All props in local coordinates, with a screen side and a visitor side.
  function screen(parent,x,w,ink,code,angle=0){
   const node=group(parent,x,1,1.98);node.rotation.y=angle;node.scale.y=.82
   P(node,0,.05,0,.69,.09,.38,shell,.035)
   P(node,0,.32,.022,.12,.58,.09,shell)
   P(node,0,.74,0,w,.98,.11,shell,.055)
   P(node,0,.759,-.059,w-.11,.82,.024,lit('#193047'))
   P(node,0, .312, -.074,.105,.023,.012,lit(ink))
   if(code){
    for(let j=0;j<6;j++)for(let k=0;k<2;k++){
     const X=w*.33-j%3*.048-k*.51
     P(node,X-.18,.492+j*.099,-.079,k?.179:.27+(j*3%4)*.05,.038,.018,lit([ink,'#88f3cf','#d69ff8','#feeaa2'][((j+k)%4)]))
    }
   }else{
    for(let j=0;j<3;j++){
     P(node,w*.31,.56+j*.207,-.081,.12,.11,.019,lit([ink,'#65decc','#ffd461'][j]))
     P(node,-.069,.57+j*.206,-.08,.73-j*.08,.055,.013,lit('#bbd3d7'))
    }
   }
   V(node,[[-.178,.83,.064],[-.073,.74,.068],[-.178,.65,.064]],.028,lit(ink))
   P(node,.081,.65,.066,.185,.046,.018,lit(cream))
  }
  function pad(node,x,z,ink,angle=.06){
   const book=group(node,x,1.018,z);book.rotation.y=angle
   P(book,0,.02,0,.88,.047,1.06,ink,.021)
   P(book,0,.064,0,.81,.049,.98,cream)
   for(let j=0;j<4;j++){
    P(book,.267,.094,.24-j*.163,.075,.009,.078,sea)
    P(book,-.093,.094,.24-j*.163,j===3?.29:.465,.009,.04,shell)
   }
   P(book,0,.116,.433,.33,.063,.084,oak)
  }
  function keyboard(node,x,z){
   P(node,x,1.036,z,1.34,.059,.41,'#e7e6db',.024)
   for(let j=0;j<3;j++)for(let k=0;k<11;k++)P(node,x-.563+.113*k,1.08,z-.11+j*.11,.089,.036,.087,k===0&&j===0?sea:'#3b5061')
  }
  for(const s of seats){
   const {x,z,yaw,i,ink}=s,n=group(root,x,0,z)
   n.rotation.y=yaw;n.userData.actor=i
   shadow(n,0,.001,1.04,6.31,5.43)
   // Backrest and casters.
   const chair=group(n);chairs.push(chair)
   P(chair,0,1.01,-.79,1.87,1.81,.36,shell,.16)
   P(chair,0,1.79,-.79,1.84,.245,.375,ink,.1)
   P(chair,0,.49,-.312,1.83,.23,1.152,shell,.1)
   for(let a of [-.75,.75])for(let v of [-.74,.133])D(chair,a,.21,v,.065,.069,.43,shell)
   for(let a of [-1.72,1.72]){
    P(n,a,.449,1.51,.42,.9,1.49,shell,.05)
    P(n,a,.078,1.51,.45,.143,1.53,oak)
   }
   P(n,0,.605,2.08,3.71,.54,.12,'#8f5840')
   P(n,0,.879,1.48,4.18,.17,1.86,oak,.067)
   P(n,0,.956,1.48,4.2,.105,1.91,'#efb777',.041)
   P(n,0,.869,2.406,2.48,.057,.024,lit(ink))
   P(n,0,1.01,1.47,2.83,.019,1.46,'#457276',.008)
   const props=links82[i].map(k=>{let p=group(n);p.userData.prop=k;return p})
   const [one,two]=props
   mug(n,-1.72,1.153,ink)
   if(i===0){
    screen(one,-.28,1.69,ink,false)
    keyboard(one,-.24,1.19);pad(two,1.28,1.52,'#499494',.16)
    plant(n,-1.66,1.02,2.01,.75)
   }else if(i===1){
    P(one,-1.084,1.184,1.82,.95,.32,.54,shell,.032)
    for(let k=0;k<4;k++){
     P(one,-1.084,1.27+k*.064,1.64+k*.119,.79,.32+k*.071,.067,[cream,ink,'#ffc474',cream][k])
     P(one,-1.084,1.349+k*.097,1.598+k*.119,.56,.049,.022,oak)
    }
    pad(n,0,1.39,'#f0b989')
    P(two,1.26,1.123,1.51,.82,.195,.8,'#615284',.055)
    for(let j=0;j<3;j++)for(let k=0;k<3;k++)P(two,1.126+k*.136,1.236,1.258+j*.119,.104,.04,.084,cream)
    P(two,1.26,1.34,1.748,.86,.133,.18,'#ffc982',.055)
    for(let x of [.911,1.612])A(two,x,1.303,1.746,.137,.112,.162,wood)
    plant(n,1.79,1.02,2.02,.67)
   }else if(i===2){
    screen(one,-.76,1.43,'#67ebed',true,-.184);screen(two,.76,1.43,ink,true,.184)
    keyboard(two,0,1.29);A(two,-1.022,1.093,1.273,.145,.097,.186,cream)
    D(n,1.73,1.232,1.21,.166,.139,.415,shell)
    for(let j=0;j<3;j++)D(n,1.641+j*.087,1.52,1.214,.029,.029,.494,palette[j]).rotation.z=.15-j*.12
   }else{
    pad(one,-.46,1.52,sea,-.119)
    for(let j=0;j<3;j++){
     P(one,-1.46,1.09+j*.123,1.95,.84,.11,.61,palette[3-j])
     P(one,-1.46,1.09+j*.123,1.944,.798,.067,.627,cream)
    }
    const stand=group(two),baseStamp=group(one)
    stands.push(baseStamp,stand)
    F(stand,1.23,1.51,1.57,.247,.049,oak).rotation.y=.18
    V(stand,[[1.42,1.31,1.57],[1.63,1.119,1.57]],.05,shell)
    D(baseStamp,.487,1.10,1.87,.161,.197,.14,'#a53d45');A(baseStamp,.487,1.24,1.87,.087,.162,.087,oak)
   }
  }
  bake(root)

  // The folder, moving shadow, chair and selection ring are allocated once.
  const shade=shadow(root,0,.018,0,3.16,2.34)
  const folder=group(root)
  P(folder,0,0,0,.87,.73,.097,'#1e7173',.03)
  P(folder,-.21,.384,0,.41,.126,.088,'#2aa79a',.026)
  for(const sign of [-1,1]){
   P(folder,0,.01,.054*sign,.746,.614,.019,'#ffeed1',.012)
   for(let j=0;j<3;j++)P(folder,0,.174-.136*j,.067*sign,.519-.077*j,.035,.012,shell)
   D(folder,.226,-.17,.075*sign,.088,.088,.023,'#f47843').rotation.x=pitch
  }
  const hoops=seats.map(({ink})=>{
   const o=group(root)
   F(o,0,.033,0,1.39,.05,lit(ink)).rotation.x=-pitch
   F(o,0,.027,0,1.53,.019,lit(ink)).rotation.x=-pitch
   return o
  })
  // Keep the bottom of the planted shoe on the floor even when the body
  // leans. The other foot rises as it swings forward.
  function step833(actor,moving){
   const body=actor.body
   const rise=moving?pose.rise:0
   const lean=body.rotation.z,sy=body.scale.y*cos(lean),sx=body.scale.x*sin(lean)
   actor.legs.forEach((leg,j)=>{
    const side=j?1:-1
    const stride=moving?side*pose.hand:0
    const angle=tween(-.64,.546*stride,rise)
    const stretch=tween(1,body.scale.y<.8?1.74:1.39,rise)
    leg.rotation.x=angle;leg.scale.y=stretch
    const sole=Math.hypot(.36*sx,.22*sy*stretch*cos(angle),.478*sy*sin(angle))
    const lift=moving?.159*pose.speed*Math.max(0,-cos(pose.gait)*side):0
    const contact=(.009+lift+sole-body.position.y-leg.position.x*sx)/sy+.49*stretch*cos(angle)+.078*sin(angle)
    leg.position.y=tween(.826,contact,rise)
   })
  }

  const icons=seats.map(({i})=>q(64,64,g=>helloMark834(g,i)))
  const reply=plane(root,0,0,0,1,1,icons[0])
  reply.visible=false
  let held=null
  function place(actors,index,style,aspect,theta,elev,zoom,ortho,perspective){
   select(index);drawStyle=style;root.visible=true
   for(const panel of treatments834) panel.visible=style==='plush'
   const {eye,look,span,fov}=camera(index,theta,elev,zoom,aspect)
   const who=actors[index]
   held=index===0?[null,who.casefile]:index===1?[who.casefile,who.phone]:index===3?[who.stamp,who.lens]:null
   const delivery=documentHere()&&paper()
   folder.visible=!!delivery;shade.visible=!!pose&&canSee(pose.from)
   if(pose)shade.position.set(pose.x,.021,pose.z)
   if(delivery){
    const d=delivery
    folder.scale.setScalar(d.scale);folder.position.set(d.x,d.y,d.z)
    folder.rotation.set(d.tilt,d.yaw,.02*pose.hand,'YXZ')
   }
   for(const {i,ink,yaw} of seats){
    const actor=actors[i],a=actor.body,loc=station(i),moving=pose?.from===i,receiving=pose?.to===i
    const back=moving?pose.rise:0
    const selected=i===index
    chairs[i].position.z=-.98*back
    chairs[i].rotation.y=moving?-.27*pose.sign*back:receiving?pose.recipient-yaw:0
    a.visible=canSee(i)&&(!selected||mode!==1||!!(moving&&pose.q>.14))
    a.position.x=loc.x;a.position.z=loc.z;a.rotation.y+=yaw
    if(moving||receiving){
     a.rotation.y=loc.yaw
     a.rotation.z=moving?.054*pose.hand:0
     if(moving){
      a.position.y=pose.lift
     }
     actor.head.rotation.x=.087+.17*pose.nod
     actor.head.rotation.y=moving?.032*pose.hand:0
     if(receiving&&pose.nod>.45){actor.smile.visible=false;actor.happy.visible=true}
     for(const prop of [actor.casefile,actor.phone,actor.lens,actor.stamp])prop.visible=false
    }
    const hello=greeting834(i)
    if(hello){
     const t=bot834.beat,side=bot834.side,pulse=sin(t*[5.7,7.1,8.28,4.2][i])
     a.rotation.y+=side*.287*hello
     actor.head.rotation.y=tween(actor.head.rotation.y,side*(.425+.069*pulse),hello)
     actor.head.rotation.x+=hello*(.127+[.08,.128,.059,.09][i]*pulse)
     actor.head.rotation.z+=side*hello*[.05,.127,.08,.165][i]*cos(t*3.68)
     if(i===2)a.position.y+=hello*(.089+.089*pulse)
     if(hello>.22){
      actor.happy.visible=true;actor.smile.visible=false
      for(const prop of [actor.casefile,actor.phone,actor.lens,actor.stamp])prop.visible=false
     }
    }
    if(i===3){
     stands[0].visible=!a.visible||!actor.stamp.visible
     stands[1].visible=!a.visible||!actor.lens.visible
    }
    step833(actor,moving)
    const ring=hoops[i];ring.visible=selected&&mode!==1
    ring.position.x=loc.x;ring.position.z=loc.z
    windows[i].material=landmarks[i]||skies[+(style==='toon')]
    if(!landmarks[i])paintWindow834(windows[i].material,style)
    walls[i].visible=-sin(yaw)*eye[0]-cos(yaw)*eye[2]<(span?.001:bounds-1.78)
   }
   const cam=span?ortho:perspective
   if(span)Object.assign(cam,{top:span/2,bottom:-span/2,left:-span*aspect/2,right:span*aspect/2})
   else {cam.fov=fov;cam.aspect=aspect}
   cam.position.set(...eye);cam.lookAt(...look);cam.updateProjectionMatrix()
   const msg=notice834()
   reply.visible=!!msg
   if(msg){
    reply.material=icons[msg.i];reply.position.set(...msg.p);reply.quaternion.copy(cam.quaternion);reply.scale.setScalar(msg.size)
   }
   return cam
  }

  function hints(cam){
   if(focus<0&&!pose&&!bot834.follow){
    const b=bot834,v=vec(b.x,.72,b.z).project(cam)
    pin834((1+v.x)/2,(1-v.y)/2,2.13/(cam.right-cam.left))
   }else chase834.hidden=true
   showPins(focus,(...p)=>{
    const v=vec(...p).project(cam)
    return v.z>1||v.z< -1?null:{x:(v.x+1)/2,y:(1-v.y)/2}
   },held)
  }
  return {root,place,hints}
 }


 
 // A low-resolution software renderer. The WebGL-free fallback uses exactly the
 // same seat positions, camera, field of view and depth tests as the pixel tab.
 let arcade
 function pixel(opts,sprite){
  if(!arcade)arcade=makeArcade()
  return arcade(opts,sprite)
 }
 function makeArcade(){
  const {floor,ceil,round,min,max,abs,hypot}=Math
  const surface=document.createElement('canvas'),cx=surface.getContext('2d')
  function texture(w,h,paint){
   const c=document.createElement('canvas')
   c.width=w;c.height=h
   const g=c.getContext('2d',{willReadFrequently:true})
   const rect=(x,y,w,h,col)=>{g.fillStyle=col;g.fillRect(round(x),round(y),round(w),round(h))}
   const disk=(x,y,r,col)=>{for(let j=-r;j<=r;j++){let a=floor(Math.sqrt(r*r-j*j));rect(x-a,y+j,a*2+1,1,col)}}
   const o={w,h,g,rect,disk,read(){o.buf=new Uint32Array(g.getImageData(0,0,w,h).data.buffer)}}
   paint?.(rect,disk,g);o.read();return o
  }
  const hues=['#9fdb36','#a15cde','#ec3655','#ffbf28'],shade=['#729220','#69419a','#a52647','#cb7722']
  const actor=seats.map(()=>texture(80,86)),back=seats.map(({i,ink})=>texture(80,86,(r,c)=>{
   const col=hues[i],s=shade[i]
   if(i===0)r(38,5,5,21,col)
   if(i===1)for(let k=0;k<12;k++){r(28,6,26,4,col);r(27+k,7+k,4,4,col);r(51-k,7+k,4,4,col)}
   if(i===2){c(40,14,9,s);c(40,13,8,col);c(40,13,4,'#543b4d');r(38,21,4,5,col)}
   if(i===3){r(38,14,5,12,col);r(38,13,11,4,col);r(45,5,4,11,col)}
   c(40,57,14,s);c(40,56,12,col)
   for(let t of [-1,1]){c(40+t*16,41,6,s);c(40+t*16,40,5,col)}
   c(40,40,17,s);c(40,38,16,col);c(38,36,14,ink);c(41,39,14,col);r(30,26,7,2,ink);r(32,24,8,2,ink)
   for(let t of [-1,1]){c(40+t*14,57,5,s);c(40+t*14,55,4,col)}
   r(24,54,32,23,'#253755');r(24,53,32,4,ink);r(28,58,24,16,'#394662');r(29,59,22,1,'#5d7393');r(38,64,5,4,'#739eb6')
  }))
  const floorPalette=['#bc7150','#d08254','#cf7950','#c47152','#d88d5d']
  const rug=texture(420,420,(r,c)=>{
   for(let j=0;j<42;j++)for(let k=0;k<10;k++){
    const x=k*53-(j%3)*13,y=j*10
    r(x,y,53,10,'#915337');r(x+1,y,52,9,floorPalette[(k+4*j)%5]);r(x+2,y+1,49,1,'#e19568')
    r(x+4+j%5*3,y+5,27,1,'#b7694e')
   }
   for(const [s,col] of [[85,'#743f36'],[83,'#16495b'],[80,'#dfb269'],[78,'#286e77'],[74,'#20556b'],[55,'#287983'],[53,'#226576'],[26,'#ffd584'],[24,'#184c62']])c(210,210,s,col)
   for(let k=0;k<32;k++){const a=k*PI/16;c(210+65*cos(a),210+65*sin(a),k%4===0?2:1,'#e8bd86')}
   for(let k=-36;k<=36;k++){let d=round((36-abs(k))/5);r(210+k,210-d,1,1+2*d,'#f0bc6e');r(210-d,210+k,1+2*d,1,'#ffdd8d')}
   c(210,210,6,'#328098')
  })
  const walls=seats.map(({i,ink})=>texture(400,240,(r,c)=>{
   r(0,0,400,240,['#394364','#605078','#384967','#4f455c'][i]);r(0,207,400,33,'#94534a')
   for(let j=0;j<26;j++)r(j*16,209,2,31,'#733c42')
   r(0,204,400,4,'#ffa764')
   r(105,94,190,108,'#172240')
   for(let j=0;j<9;j++)r(109,99+j*11,182,11,['#16234a','#1c2c60','#242e6b','#393880','#524989','#665293','#a26389','#e4898d','#ffb282'][j])
   for(let j=0;j<63;j++)r(110+j*31%178,102+j*j*3%57,1,1,'#bce3ff')
   c(237,125,10,'#fff1a2');c(241,122,9,'#242e6b')
   for(let j=0;j<20;j++){
    let u=110+j*9,v=150+j*j*13%37
    r(u,v,10,198-v,j%2?'#243669':'#17203e')
    for(let n=v+2;n<194;n+=5)r(u+2+(j+n)%2*4,n,2,2,j%3?'#fbb56c':'#8dc4f0')
   }
   for(let u of [168,230])r(u,96,3,104,'#292034')
   if(i===1){
    r(109,99,182,99,'#574778')
    for(let n=0;n<3;n++)for(let j=0;j<4;j++){
     const x=117+n*58,y=107+j*22;r(x,y,49,16,['#ffe2a0','#b4dfd9','#edc7ff','#fba895'][(n+j*3)%4])
     r(x+4,y+4,5,5,'#9a5278');r(x+14,y+4,24,3,'#7c5d85');r(x+14,y+10,29,2,'#7c5d85')
    }
   }else if(i===2){
    r(109,99,182,99,'#3b5e71')
    for(let n=0;n<4;n++)for(let j=0;j<7;j++){
     const x=112+n*45,y=102+j*14;r(x,y,41,11,'#12273b');for(let k=0;k<5;k++)r(x+2+k*4,y+3,2,5,'#3c5c6f')
     for(let k=0;k<3;k++)r(x+25+k*5,y+4,3,3,['#83e4df','#31556d','#ffc590'][(n*7+j*3+k+j)%3])
    }
   }else if(i===3){
    for(let j=0;j<5;j++)r(109,99+j*20,182,20,['#654679','#c57083','#fbab7c','#ffd389','#925375'][j])
    c(154,130,17,'#ffeaab')
    for(let j=0;j<3;j++)for(let x=109;x<291;x++){const y=round(150+j*17+9*cos(x*.06+j*3)+5*sin(x*.17+j));r(x,y,1,199-y,['#a56179','#71415f','#363352'][j])}
   }
   r(99,199,202,4,'#e79464')
   for(let u of [139,260]){
    r(u,92,1,28,'#392941');for(let k=0;k<10;k++)r(u-k,114+k,k*2+1,1,'#f6aa44')
    r(u-8,124,17,2,'#ffec9d')
   }
   r(20,139,64,101,'#512c42')
   for(let z=0;z<4;z++){
    for(let j=0;j<9;j++)r(25+j*6,146+z*24+(j%4),5,16-j%4,['#ff9e6b','#7eb8ff','#65b38d','#ebcf91'][(j+z+i)%4])
    r(20,161+z*24,64,3,'#d98759')
   }
   r(310,198,66,42,'#203653');r(307,195,72,4,'#e39570')
   for(let u of [323,357]){r(u-6,184,13,11,'#f0ae7d');c(u-4,181,6,'#288772');c(u+4,178,6,'#53b985');r(u-1,170,4,12,'#94dc74')}
   c(337,151,21,'#87503f');c(337,151,18,'#ffdb92');r(336,139,3,14,'#273454');r(327,150,12,3,'#273454')
   r(182,106,36,4,ink)
  }))
  let w,h,image,buf,depth,ids
  const colors=new Map()
  function rgb(col){
   if(colors.has(col))return colors.get(col)
   const c=parseInt(col.slice(1),16),val=(0xff000000|c>>16|c&65280|(c&255)<<16)>>>0
   colors.set(col,val);return val
  }
  const frames=[]
  function quad(a,b,c,d,paint,id=-1){frames.push([a,b,c,d,typeof paint==='string'?rgb(paint):paint,id])}
  quad([-bounds,0,-bounds],[bounds,0,-bounds],[bounds,0,bounds],[-bounds,0,bounds],rug)
  const panel='#2d405b',black='#182438',paperColor='#ffefc9',tan='#ac6343',cream='#edb975',teal='#478c87'
  for(const {i,point,ink} of seats){
   quad(point(-bounds,12,R-bounds),point(bounds,12,R-bounds),point(bounds,0,R-bounds),point(-bounds,0,R-bounds),walls[i])
   function box(x,y,z,width,height,length,col,front=col,side=front,id=i){
    const half=width/2,h=length/2
    const a=point(x-half,y,z-h),b=point(x+half,y,z-h),c=point(x+half,y,z+h),d=point(x-half,y,z+h)
    const u=[a[0],y-height,a[2]],v=[b[0],y-height,b[2]],t=[c[0],y-height,c[2]],r=[d[0],y-height,d[2]]
    quad(a,b,c,d,col,id);quad(a,b,v,u,front,id);quad(c,d,r,t,front,id)
    quad(b,c,t,v,side,id);quad(d,a,u,r,side,id)
   }
   box(0,.018,1.1,4.5,.013,2.82,'#8c5051')
   for(const k of [-1.73,1.73])box(k,.94,1.4,.39,.94,1.5,panel,panel,black)
   box(0,.982,1.48,4.21,.23,1.9,cream,tan,'#88483c')
   box(0,1.023,1.48,4.29,.08,1.96,'#ffd291','#ee9259',tan)
   box(0,.92,2.472,2.3,.07,.04,ink);box(0,1.037,1.48,2.62,.011,1.54,teal)
   box(-1.69,1.385,1.13,.32,.36,.34,ink,hues[i],shade[i]);box(-1.69,1.397,1.13,.244,.02,.243,'#512932')
   const [op1,op2]=links82[i]
   function screen(x,width,id){
    box(x,1.144,1.91,.59,.11,.3,panel);box(x,1.42,1.91,.1,.29,.14,panel)
    box(x,2.054,1.91,width,.86,.107,'#3b4c67',panel,black,id)
    box(x,1.98,1.844,width-.12,.71,.03,black,black,black,id)
    box(x,1.674,1.978,.265,.066,.02,ink,ink,ink,id)
    for(let j=0;j<4;j++)box(x+(j%3)*.073,1.398+j*.145,1.814,width*(j%2?.51:.34),.062,.02,j%2?ink:'#7ffbe2')
   }
   function paperPad(x,id){
    box(x,1.104,1.53,.81,.06,.97,paperColor,tan,tan,id)
    for(let k=0;k<4;k++)box(x,1.113,1.25+k*.17,.56,.02,.047,panel,panel,panel,id)
   }
   if(i===0||i===2){
    if(!i){screen(-.28,1.59,op1);paperPad(1.29,op2)}
    else {screen(-.78,1.43,op1);screen(.78,1.43,op2)}
    box(i?0:-.29,1.11,1.26,1.39,.07,.43,paperColor,panel,black)
    for(let j=0;j<2;j++)box(i?0:-.29,1.12,1.19+j*.153,1.21,.01,.082,panel)
   }else if(i===1){
    box(-1.13,1.37,1.76,.86,.33,.54,panel,panel,black,op1)
    for(let j=0;j<3;j++)box(-1.13,1.48+j*.1,1.61+j*.141,.74,.24,.07,paperColor,j%2?ink:paperColor,tan,op1)
    paperPad(0,i);box(1.26,1.267,1.52,.88,.22,.78,'#77538a',panel,black,op2)
    box(1.26,1.43,1.71,.96,.16,.22,cream,cream,tan,op2);box(1.26,1.29,1.376,.47,.04,.24,paperColor)
   }else{
    paperPad(-.46,op1)
    for(let j=0;j<3;j++)box(-1.52,1.16+.123*j,1.85,.93,.112,.71,teal,j===1?paperColor:tan,panel)
    box(.43,1.227,1.87,.35,.184,.35,'#e26558','#b04856')
    box(1.25,1.16,1.46,.34,.112,.36,tan)
    box(1.25,1.687,1.46,.51,.55,.12,tan,tan,black,op2);box(1.25,1.599,1.46,.37,.36,.14,'#7ad6cf','#7ad6cf',panel,op2)
   }
  }


  const robot834=texture(64,44),marks=seats.map(({i})=>texture(64,64,(r,c,g)=>helloMark834(g,i)))
  const files=texture(26,24,(r,c)=>{
   r(1,3,24,21,'#0b555a');r(2,1,11,4,'#30bcaa');r(2,4,22,19,'#30a59b')
   r(4,5,18,16,'#fff7cf');for(let a=0;a<3;a++)r(6,7+a*3,13-2*a,2,'#334e67')
   c(18,17,2,'#df5958')
  })
  const chairs=seats.map(({ink})=>texture(32,32,(r,c)=>{
   r(1,1,30,24,'#253755');r(2,1,28,4,ink);r(4,7,24,15,'#394662')
   r(2,23,28,4,'#17293e');r(14,26,4,5,'#17293e');r(6,30,20,2,'#17293e')
  }))
  const rings=seats.map(({ink})=>texture(72,72,(r,c,g)=>{
   c(36,36,35,ink);g.globalCompositeOperation='destination-out';c(36,36,32,'black')
  }))
  const shadow=texture(36,36,(r,c)=>c(18,18,17,'#754846'))
  return function draw({canvas,width,height,pick,time,theta,elev,zoom},sprite){
   select(pick);drawStyle="pixel"
   const backdrop=walls[0],dayTime=day834()
   if(backdrop.skyKey!==dayTime.key){
    const ctx=backdrop.g
    ctx.save();ctx.beginPath();ctx.rect(109,99,182,99);ctx.clip()
    ctx.translate(109,99);pixelSky834(ctx,182,85,0);ctx.restore()
    for(const x of [168,230])backdrop.rect(x,96,3,104,'#292034')
    backdrop.read();backdrop.skyKey=dayTime.key
   }
   const aspect=width/height
   const hh=max(122,min(172,round(height*.43))),ww=max(32,min(790,round(hh*aspect)))
   if(ww!==w||hh!==h){
    surface.width=w=ww;surface.height=h=hh
    image=cx.createImageData(w,h);buf=new Uint32Array(image.data.buffer)
    depth=new Float32Array(w*h);ids=new Array(w*h)
   }
   depth.fill(0);ids.fill(-1);buf.fill(rgb('#202e49'))
   const {eye:e,look:l,fov,span}=camera(pick,theta,elev,zoom,aspect),scale=span?h/span:h/2/Math.tan(fov*PI/360)
   const dx=l[0]-e[0],dy=l[1]-e[1],dz=l[2]-e[2],d=hypot(dx,dy,dz),len=hypot(dx,dz)
   const fx=dx/d,fy=dy/d,fz=dz/d,rx=-dz/len,rz=dx/len,ux=-fy*dx/len,uy=len/d,uz=-fy*dz/len
   function view(p,u=0,v=0){
    const x=p[0]-e[0],y=p[1]-e[1],z=p[2]-e[2]
    return [(x*rx+z*rz)*scale,(-x*ux-y*uy-z*uz)*scale,x*fx+y*fy+z*fz,u,v]
   }
   function project(a){
    const q=span?1:1/a[2]
    return [w/2+a[0]*q,h/2+a[1]*q,span?64-a[2]:q,a[3]*q,a[4]*q]
   }
   function tri(a,b,c,col,id){
    const x0=max(0,ceil(min(a[0],b[0],c[0]))),x1=min(w-1,floor(max(a[0],b[0],c[0])))
    const y0=max(0,ceil(min(a[1],b[1],c[1]))),y1=min(h-1,floor(max(a[1],b[1],c[1])))
    if(x0>x1||y0>y1)return
    const det=(b[1]-c[1])*(a[0]-c[0])+(c[0]-b[0])*(a[1]-c[1])
    if(abs(det)<.000001)return
    const ii=(b[1]-c[1])/det,jj=(c[1]-a[1])/det
    const solid=typeof col==='number'
    for(let y=y0;y<=y1;y++){
     let i=(x0-c[0])*ii+(c[0]-b[0])*(y-c[1])/det
     let j=(x0-c[0])*jj+(a[0]-c[0])*(y-c[1])/det
     for(let x=x0,m=y*w+x;x<=x1;x++,m++,i+=ii,j+=jj){
      const k=1-i-j
      if(i<-.00001||j<-.00001||k<-.00001)continue
      const z=i*a[2]+j*b[2]+k*c[2]
      if(z<=depth[m])continue
      if(solid)buf[m]=col
      else{
       const iz=span?1:1/z
       const U=max(0,min(col.w-1,floor((i*a[3]+j*b[3]+k*c[3])*iz*col.w)))
       const V=max(0,min(col.h-1,floor((i*a[4]+j*b[4]+k*c[4])*iz*col.h)))
       const v=col.buf[V*col.w+U]
       if(!(v>>>24))continue
       buf[m]=v
      }
      depth[m]=z;ids[m]=id
     }
    }
   }
   function face(a,b,c,d,col,id){
    let row=[view(a),view(b,1,0),view(c,1,1),view(d,0,1)]
    if(row.some(v=>v[2]<.08)){
     const pts=[]
     let v=row[3]
     for(const p of row){
      if((v[2]<.08)!==(p[2]<.08)){
       const t=(.08-v[2])/(p[2]-v[2])
       pts.push(v.map((q,j)=>q+t*(p[j]-q)))
      }
      if(p[2]>=.08)pts.push(p)
      v=p
     }
     row=pts
    }
    if(row.length<3)return
    const aa=project(row[0])
    let bb=project(row[1])
    for(let n=2;n<row.length;n++){const cc=project(row[n]);tri(aa,bb,cc,col,id);bb=cc}
   }
   for(let f=0;f<frames.length;f++){
    const row=frames[f]
    if(row[4]?.w===400){const {yaw}=seats[walls.indexOf(row[4])];if(-sin(yaw)*e[0]-cos(yaw)*e[2]>(span?.001:bounds-.1))continue}
    face(...row)
   }
   for(const {i,point} of seats){
    const {x,z,yaw}=station(i),walking=i===pose?.from,receiving=i===pose?.to
    const rise=walking?pose.rise:0
    if(walking&&rise>.05&&canSee(i)){
     const cz=-.69-rise*.97
     face(point(-.94,1.86,cz),point(.94,1.86,cz),point(.94,0,cz),point(-.94,0,cz),chairs[i],i)
     face([x-1.12,.04,z-.86],[x+1.12,.04,z-.86],[x+1.12,.04,z+.86],[x-1.12,.04,z+.86],shadow,i)
    }
    if(!canSee(i))continue
    if(i===pick&&mode===1&&!(walking&&pose.q>.14))continue
    if(i===pick&&mode!==1)face([x-1.5,.06,z-1.5],[x+1.5,.06,z-1.5],[x+1.5,.06,z+1.5],[x-1.5,.06,z+1.5],rings[i],i)
    const rear=(span?-dx:e[0]-x)*sin(yaw)+(span?-dz:e[2]-z)*cos(yaw)<-.8
    const art=actor[i]
    art.g.clearRect(0,0,80,86)
    if(rear)art.g.drawImage(back[i].g.canvas,0,0)
    else if(((span?-dx:e[0]-x)*sin(yaw)+(span?-dz:e[2]-z)*cos(yaw))/(Math.hypot(span?-dx:e[0]-x,span?-dz:e[2]-z)||1)<.57)side834(art.g,i,sin(yaw)*rx+cos(yaw)*rz<0,time,walking||receiving)
    else sprite(art.g,i)
    if(rise>.025){
     const col=hues[i],dark=shade[i],light=seats[i].ink
     const side=sin(yaw)*rx+cos(yaw)*rz
     art.g.clearRect(0,61,80,25)
     if(rear){art.g.clearRect(0,54,80,10);art.rect(27,54,26,10,col)}
     for(const j of [-1,1]){
      const stride=j*pose.hand,up=pose.speed*max(0,cos(pose.gait)*j)
      const foot=40+j*6+stride*side*8,y=round(72+5*rise-4*up)
      for(let k=0;k<=y-61;k++)art.rect(40+j*6-4+stride*side*8*k/(y-61||1),61+k,9,1,k>6?dark:col)
      art.rect(foot-5,y-2,11,4,dark);art.rect(foot-4,y-3,9,3,col);art.rect(foot-3,y-3,5,1,light)
      if(pose.show<.1){art.disk(round(40+j*14-stride*side*6),round(58+stride*3),5,dark);art.disk(round(40+j*14-stride*side*6),round(57+stride*3),4,col)}
     }
    }
    if((walking||receiving)&&pose.reach>.05){
     const v=sin(yaw)*rx+cos(yaw)*rz
     for(const j of [-1,1]){
      const start=40+j*12,target=40+v*20+j*4
      for(let k=0;k<6;k++)art.disk(round(tween(start,target,k/5*pose.reach)),round(57-k*.82*pose.reach),4,k===5?seats[i].ink:hues[i])
     }
    }
    const hello=greeting834(i)
    if(hello&&!rear){
     const col=hues[i],sign=bot834.side
     const wave=sin(bot834.beat*[8,5.1,10.3,4.5][i]),hand=round(56-hello*(15+wave*5))
     for(const j of (i===2?[-1,1]:[sign])){
      for(let k=0;k<=7;k++){
       const x=round(40+j*(11+(7+2*wave)*k/7))
       art.disk(x,round(tween(56,hand,k/7)),4,k===7?seats[i].ink:col)
      }
     }
    }
    art.read()
    const lift=walking?pose.lift:receiving?-.12*pose.nod:hello*(.12+.14*sin(bot834.beat*(i===2?9:6)))
    const ht=4.89+sin(time*2.5+i)*.049+lift
    const u=(a,y)=>[x+rx*a+(span?fx*y*.54:0),y,z+rz*a+(span?fz*y*.54:0)]
    face(u(-2.41,ht),u(2.41,ht),u(2.41,-.43+lift),u(-2.41,-.43+lift),art,i)
   }
   if(peek834()){
    const {x,z,yaw,time:t,hello}=sweep834(false)
    const side=sin(yaw)*rx+cos(yaw)*rz
    const rear=((span?-dx:e[0]-x)*sin(yaw)+(span?-dz:e[2]-z)*cos(yaw))<0&&Math.abs(side)<.65
    robot834.g.clearRect(0,0,64,44)
    dust834(robot834.g,t,side,rear,hello)
    robot834.read()
    const u=(a,y)=>[x+rx*a+(span?fx*y*.56:0),y,z+rz*a+(span?fz*y*.56:0)]
    face(u(-1.24,1.62),u(1.24,1.62),u(1.24,-.08),u(-1.24,-.08),robot834,-1)
    const msg=notice834()
    if(msg){
     const [cx,cy,cz]=msg.p,k=msg.size*.5
     const point=(a,b)=>[cx+rx*a+ux*b,cy+uy*b,cz+rz*a+uz*b]
     face(point(-k,k),point(k,k),point(k,-k),point(-k,-k),marks[msg.i],-1)
    }
    if(pick<0&&!pose&&!bot834.follow){
     const at=project(view(u(0,.74)))
     pin834(at[0]/w,at[1]/h,2.15*scale/w)
    }else chase834.hidden=true
   }
   const parcel=documentHere()&&paper()
   if(parcel){
    const {x,y,z,scale}=parcel
    const pt=(a,b)=>[x+rx*a*scale-fx*.37+(span?fx*y*.54:0),y+b*scale,z+rz*a*scale-fz*.37+(span?fz*y*.54:0)]
    face(pt(-.51,.45),pt(.51,.45),pt(.51,-.45),pt(-.51,-.45),files,pose.from)
   }
   cx.putImageData(image,0,0)
   const context=canvas.getContext('2d')
   const cw=round(width*min(devicePixelRatio||1,2)),ch=round(height*min(devicePixelRatio||1,2))
   if(canvas.width!==cw||canvas.height!==ch){canvas.width=cw;canvas.height=ch}
   context.imageSmoothingEnabled=false;context.drawImage(surface,0,0,cw,ch)
   showPins(pick,(...p)=>{const u=view(p),a=project(u);return u[2]>.1?{x:a[0]/w,y:a[1]/h}:null})
   return {w,h,hit:(x,y)=>{const id=ids[floor(y*h)*w+floor(x*w)];return id===-1?null:id}}
  }
 }


 const api={pixel,make3D,teamActor834,day834,previewTime834,paintWindow834,pixelSky834,teamWave834,teamJob834,cleaner834,lounge834,quiet834,allow834,checkMotion834,side834,teamPixel834,follow834,pin834,sweep834,peek834,select,active,canSee,tick,dispatch,handoff,arm,manual,pause,demo,get visit(){return current?{kind:current.kind,from:current.from,to:current.to,end:current.end,phase:pose.phase,t:pose.t,q:pose.q,x:pose.x,z:pose.z,waiting:queue.length,cancelled:!!current.cancelled}:null},redraw:null,get mode(){return mode},get focus(){return focus}}
 return api
})()


})()
