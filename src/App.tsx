import {useState, type ReactNode} from 'react'
import {ArrowRight,ArrowLeft,AudioLines,BookOpen,Check,ChevronRight,Command,Download,FolderOpen,Globe,Headphones,Info,Keyboard,Languages,LayoutGrid,LockKeyhole,Mic,Plus,Settings2,ShieldCheck,SlidersHorizontal,Trash2,X, type LucideIcon} from 'lucide-react'
import {models,modes,pages,useNative,type Page,type Prefs,type State} from './state'
import './style.css'

const icons=[LayoutGrid,Settings2,Keyboard,Languages,SlidersHorizontal,BookOpen,ShieldCheck,Info]
const steps=['Welcome','Permissions','Shortcut','Speech model','Sound check','Try VOX']
function Mark(){return <div className="brand"><span className="mark">{[10,18,26,18,10].map((h,i)=><i key={i} style={{height:h}}/>)}</span>VOX</div>}
function Row({title,detail,children,icon:Icon}:{title:string,detail?:string,children?:ReactNode,icon?:LucideIcon}){
 return <div className="row">{Icon&&<Icon size={19}/>}<div className="label"><strong>{title}</strong>{detail&&<p>{detail}</p>}</div>{children}</div>
}
function Select({value,options,change,label}:{value:string,options:(string|string[])[],change:(v:string)=>void,label:string}){
 return <select aria-label={label} value={value} onChange={e=>change(e.target.value)}>{options.map(o=>typeof o==='string'?<option key={o}>{o}</option>:<option key={o[0]} value={o[0]}>{o[1]}</option>)}</select>
}
function Toggle({on,change,label}:{on:boolean,change:()=>void,label:string}){
 return <button aria-label={label} role="switch" aria-checked={on} onClick={change} className={'switch '+(on?'on':'')}><i/></button>
}
function Wave({shortcut}:{shortcut:string}){
 return <div className="illustration" aria-hidden="true">
  <div className="waves">{Array.from({length:115},(_,i)=>{
   const x=Math.abs(i-57)
   const amp=8+96*Math.exp(-((x-18)**2)/32)+46*Math.exp(-((x-32)**2)/50)+23*Math.exp(-((x-43)**2)/50)
   return <i key={i} style={{height:amp*(.45+.5*Math.abs(Math.sin(i*31.72))+.22*Math.cos(i*.65)),opacity:Math.max(.08,1-x/60+.18),animationDelay:(i%15)*-.19+'s'}}/>
  })}</div>
  <div className="keycap">{shortcut==='Fn'?<><Globe size={26}/><b>fn</b></>:<b>{shortcut}</b>}</div>
 </div>
}
function Badge({yes,text}:{yes:boolean,text:string}){
 return <span className={'badge '+(yes?'positive':'')}><i/>{text}</span>
}
type Send = (id:string)=>void
type Save = (p:Partial<Prefs>)=>void
type Panel = {s:State,send:Send,save:Save}
function Permissions({s,send}:Panel){
 return <><section>{([
 ['Microphone','Capture audio only during dictation or a test.',s.mic==='Allowed','mic',Mic],
 ['Accessibility','Insert text at a verified caret in other apps.',s.ax,'ax',Command],
 ['Shortcut access','Listen for your keys while VOX is in the background.',s.tap,'keys',Keyboard]
 ] as const).map(([name,desc,on,id,icon])=><Row key={id} title={name} detail={desc} icon={icon}>{on?<Badge yes text="Enabled"/>:<button onClick={()=>send(id)}>{id==='mic'&&s.mic==='Not requested'?'Allow':'Set up'}<ArrowRight/></button>}</Row>)}</section>
 <p className="hint">In Privacy &amp; Security, enable VOX under Accessibility and, if needed, Input Monitoring. Reopen VOX if access doesn’t refresh.</p></>
}
function ModelPanel({s,save,send}:Panel){
 const [id,title,mb,detail]=models.find(m=>m[0]===s.prefs.model)!
 const installed=s.ready.includes(id)
 return <><section><Row title="Local model" detail={detail}><Select label="Local model" value={id} options={models.map(m=>[m[0],m[1]+' · '+m[2]])} change={model=>!s.loading&&save({model})}/></Row>
 <Row title={installed?title+' is verified':'Install '+title+' · '+mb} detail={installed?'Available offline on this Mac.':'Choose an official file or download it from Hugging Face.'}>
 {installed?<Badge yes text="Ready"/>:s.loading?<button onClick={()=>send('cancelDownload')}>Cancel</button>:<><button onClick={()=>send('import')}><FolderOpen/>Import</button><button className="primary" onClick={()=>send('download')}><Download/>Download</button></>}</Row>
 {s.loading&&<progress value={s.progress||undefined} max="1"/>}</section>
 <p className="hint">{s.modelStatus||('File: ggml-'+id+'.bin. Allow twice the model size for installation. Models are checked with SHA-256.')}</p></>
}
function Shortcuts({s,save,send,setup=false}:Panel&{setup?:boolean}){
 const p=s.prefs
 function binding(key:'primary'|'alternate'|'cancel',label:string){
  const value=p[key], choices=key==='cancel'?['Escape']:['Fn','Right Option','Right Command',...(key==='alternate'?['Off']:[])]
  const custom=!choices.includes(value)
  const change=(v:string)=>{
   if(key==='primary'&&v===p.alternate)save({primary:v,alternate:p.primary})
   else if(key==='alternate'&&v===p.primary&&p.alternate!=='Off')save({primary:p.alternate,alternate:v})
   else save({[key]:v})
  }
  return <Row title={label}><Select label={label} value={custom?'Custom':value} change={v=>change(v==='Custom'?(['⌃⌥V','⌃⌥B','⌃⌥K','⌃⌥G'].find(c=>![p.primary,p.alternate,p.cancel].includes(c))||'⌃⌥X'):v)} options={[...choices,'Custom']}/>
   {custom&&<><Select label="Modifiers" value={value.slice(0,2)} options={['⌃⌥','⌃⇧','⌘⇧','⌃⌘']} change={v=>change(v+value.slice(2))}/>
   <Select label="Letter" value={value.slice(2)} options={[...'ABCDEFGHIJKLMNOPQRSTUVWXYZ','Space']} change={v=>change(value.slice(0,2)+v)}/></>}
  </Row>
 }
 return <><section>{binding('primary','Primary shortcut')}{binding('alternate','Alternative')}{!setup&&binding('cancel','Cancel dictation')}
 <Row title="Activation"><Select label="Activation" value={p.behavior} options={['Hold','Toggle']} change={behavior=>save({behavior})}/></Row>
 <Row icon={Keyboard} title={s.testing?s.testResult||'Press your shortcut now':'Check shortcut'} detail={s.tap?'Test without using the microphone.':'Allow keyboard access first.'}><button disabled={!s.tap} onClick={()=>send('test')}>{s.testing?'End test':'Test shortcut'}</button></Row></section>
 <p className="hint">In System Settings → Keyboard, set Globe to “Do Nothing”. If Fn isn’t detected, try Right Option. VOX listens passively. Other apps may also use these keys. Custom keys use US positions.</p></>
}
function Language({s,save}:Panel){
 return <section><Row title="Spoken language" detail="Auto detects the dominant language in each window."><Select label="Spoken language" value={s.prefs.language} options={['Auto','English','Hindi','Hinglish']} change={language=>save({language})}/></Row></section>
}
function MicPanel({s,save,send,practice=false}:Panel&{practice?:boolean}){
 const device=s.prefs.device
 return <section>{!practice&&<Row title="Audio input" icon={Headphones}><Select label="Audio input" value={device} options={[['','System default'],...s.devices.map(d=>[d.id,d.name]),...(device&&!s.devices.some(d=>d.id===device)?[[device,'Disconnected']]:[])]} change={device=>save({device})}/></Row>}
 <Row icon={Mic} title={s.ending?'Finishing…':s.active?'Listening':s.busy?'Starting…':practice?'Live preview':'Microphone test'} detail={practice?'Read a sentence aloud. Check the floating preview.':'Speak to check the input level.'}><button className={s.busy?'':'primary'} disabled={s.ending} onClick={()=>send(s.busy?'stop':practice?'practice':'meter')}>{s.busy?'Stop test':'Start test'}</button></Row>
 <div className="meter">{Array.from({length:50},(_,i)=><i key={i} className={i<50*s.level?'lit':''}/>)}</div></section>
}
function Dictionary({s,save}:Panel){
 const [spoken,setSpoken]=useState(''),[written,setWritten]=useState('')
 const list=s.prefs.dictionary
 return <>
 <form onSubmit={e=>{e.preventDefault();if(!spoken.trim())return;save({dictionary:[...list.filter(t=>t.spoken.toLowerCase()!==spoken.trim().toLowerCase()),{spoken:spoken.trim(),written:written.trim()||spoken.trim()}]});setSpoken('');setWritten('')}}>
 <input maxLength={60} placeholder="Spoken word or phrase" aria-label="Spoken word" value={spoken} onChange={e=>setSpoken(e.target.value)}/>
 <input maxLength={60} placeholder="Preferred spelling" aria-label="Preferred spelling" value={written} onChange={e=>setWritten(e.target.value)}/>
 <button className="primary" disabled={!spoken.trim()||list.length>=200}><Plus/>Add</button></form>
 <p className="hint">Up to 200 entries. Add a name on its own to hint the model, or specify a replacement. Re-adding a phrase updates its spelling.</p>
 <section>{list.length?list.map((word,i)=><Row key={i} title={word.spoken}><span>{word.written}</span><button aria-label="Remove" onClick={()=>save({dictionary:list.filter((_,j)=>j!==i)})}><Trash2/></button></Row>):<Row icon={BookOpen} title="Your dictionary is empty" detail="Add names, technical terms, or words you use frequently."/>}</section></>
}

const descriptions=[
 'Check your setup and try dictation without leaving VOX.',
 'Choose how VOX runs on this Mac.',
 'Use either shortcut from another app. Check for conflicts before dictating.',
 'Choose what you speak and which microphone listens.',
 'Speech runs on this Mac. Pick a model and a writing style.',
 'Teach VOX how to spell your words.',
 'Your voice stays on this Mac.',
 'A local voice typing utility for macOS.'
]
function Settings({s,save,send,page,go,setup}:{page:Page,go:(v:Page)=>void,setup:()=>void}&Panel){
 const p=s.prefs
 const props={s,save,send}
 const ready=s.ax&&s.tap&&s.mic==='Allowed'&&s.ready.includes(p.model)
 const switcher=(key:'background'|'hud'|'sound',title:string,detail:string)=><Row title={title} detail={detail}><Toggle label={title} on={p[key]} change={()=>save({[key]:!p[key]})}/></Row>
 function body(){
 switch(page){
 case 'Overview':return <><div className="preview"><Wave shortcut={p.primary}/><h2>{p.behavior==='Hold'?'Hold':'Press'} {p.primary} to dictate</h2><p>{p.behavior==='Hold'?'Release to finish.':'Press again to finish.'} Use {p.cancel} to cancel.</p></div>
 <section><Row title={ready?'Ready for dictation':'Setup needs attention'} detail={ready?'Test the shortcut on this keyboard before use.':'Check microphone, access, and your local model.'} icon={ShieldCheck}><button onClick={setup}>Review setup<ChevronRight/></button></Row>
 <Row title={p.language+' · '+p.mode} detail={models.find(m=>m[0]===p.model)?.[1]+' model'} icon={AudioLines}><button onClick={()=>go('Transcription')}>Configure</button></Row></section>
 <div className="actions"><button onClick={()=>send(s.busy?'stop':'practice')}>{s.busy?'Stop test':'Try live preview'}</button></div></>
 case 'General':return <><section>
 <Row title="Launch at login" detail="Register VOX with macOS Login Items."><Toggle label="Launch at login" on={s.login} change={()=>send('login')}/></Row>
 {switcher('background','Start in background','Open only the menu bar item at launch.')}
 <Row title="Appearance"><Select label="Theme" value={p.theme} options={['Dark','Light','System']} change={theme=>save({theme})}/></Row></section>
 <section>{switcher('hud','Floating widget','Show live words and the input waveform. The menu bar mic stays visible during capture.')}{switcher('sound','Sound feedback','Play short sounds at the start and end.')}</section></>
 case 'Shortcuts':return <Shortcuts {...props}/>
 case 'Language':return <><Language {...props}/><p className="hint">Hinglish adds Hindi and English vocabulary hints to Auto. Mixed speech may use Latin or Devanagari script. Translation is off.</p><MicPanel {...props}/></>
 case 'Transcription':return <><ModelPanel {...props}/><section><Row title="Writing style" detail={modes[p.mode]}><Select label="Writing style" value={p.mode} options={Object.keys(modes)} change={mode=>save({mode})}/></Row></section><p className="hint">Styles use local rules. Raw applies your dictionary without additional editing. Earlier words already typed are never rewritten.</p></>
 case 'Dictionary':return <Dictionary {...props}/>
 case 'Privacy':return <><Permissions {...props}/><h3>What stays on this Mac</h3><p>VOX stores preferences, dictionary entries, and installed models. It keeps audio and recognition text in memory during use, with no recording files, history, clipboard copies, or analytics.</p><p>Ending a session releases buffers and stops the decoder. This cannot guarantee forensic erasure from memory, system swap, or diagnostics. Other apps may save inserted text. Cancelling leaves words already typed.</p><p>Keyboard monitoring checks shortcuts without keeping a keystroke log. Only model downloads you request contact Hugging Face.</p></>
 case 'About':return <><section><Row icon={AudioLines} title="VOX 0.1.0" detail="Apple Silicon · macOS 14 or later"/><Row title="Speech engine" detail="whisper.cpp 1.9.5 · Metal acceleration"/><Row title="Desktop" detail="Swift, AppKit, Tauri 2 and React"/></section><h3>Using VOX</h3><p>Close this window to keep VOX in the menu bar. Place the caret in a supported editor with no selection, then use your shortcut. Switch applications or press {p.cancel} to cancel. If VOX cannot verify typing, try TextEdit.</p><button onClick={setup}>Review setup</button></>
 }
 }
 return <><header><h1>{page}</h1><p>{descriptions[pages.indexOf(page)]}</p></header>{body()}</>
}
export function App(){
 const {s,page,go,run,fault}=useNative()
 const [step,setStep]=useState(0),[review,setReview]=useState(false)
 if(fault||!s)return <div className="load"><Mark/>{fault&&<button onClick={()=>run()}>Reconnect to VOX</button>}</div>
 const p=s.prefs,setup=!p.complete||review
 const save:Save=part=>void run('save',{...p,...part})
 const send:Send=id=>void run(id)
 const props={s,save,send}
 const leave=()=>{if(s.testing)send('test');if(s.busy)send('cancel')}
 function finish(){leave();save({complete:true});setReview(false);go('Overview');setStep(0)}
 const headline=['Welcome to VOX','Connect to macOS','Choose your shortcut','Choose a local voice model','Check your microphone','Try live dictation']
 const sub=['Type with your voice in the app you’re already using.','VOX checks these permissions directly with macOS.','Pick a combination that feels comfortable to hold.','Install one multilingual model to transcribe offline.','Choose an input and watch the level respond as you speak.','Preview a short phrase before you start typing in other apps.']
 return <div className={'app '+p.theme}>
 <div className="drag" data-tauri-drag-region/>
 <aside><Mark/>
 {setup?<><small>GET STARTED</small><nav>{steps.map((label,i)=><button key={label} className={i===step?'selected':''} onClick={()=>{leave();setStep(i)}}><span className={'num '+(i<step?'past':'')}>{i+1}</span>{label}</button>)}</nav></>:<nav>{pages.map((name,i)=>{const Icon=icons[i];return <button key={name} className={name===page?'selected':''} onClick={()=>{leave();go(name)}}><Icon/>{name}</button>})}</nav>}
 <div className="foot"><LockKeyhole/>On-device only</div></aside>
 <main><article key={setup?step:page}>
 {setup?<><header><h1>{headline[step]}</h1><p>{sub[step]}</p></header>
 {step===0&&<><Wave shortcut={p.primary}/><div className="guide">
 <Row icon={Keyboard} title={p.behavior==='Hold'?'Hold your shortcut':'Press your shortcut'} detail={'Place your cursor in a text field, then '+(p.behavior==='Hold'?'hold ':'press ')+p.primary+'.'}/>
 <Row icon={AudioLines} title="Speak naturally" detail="Stable words appear at the cursor while you speak."/>
 <Row icon={Check} title={p.behavior==='Hold'?'Release to finish':'Press again to finish'} detail="VOX finishes the last phrase and stops listening."/></div></>}
 {step===1&&<Permissions {...props}/>}
 {step===2&&<Shortcuts {...props} setup/>}
 {step===3&&<><Language {...props}/><ModelPanel {...props}/></>}
 {step>=4&&<><MicPanel {...props} practice={step===5}/><p className="hint">Each test stops after 20 seconds. Test audio stays in memory. Nothing is inserted into other apps.</p></>}
 </>:<Settings {...props} page={page} go={go} setup={()=>{setStep(0);setReview(true)}}/>}
 </article>
 {s.message&&<div className="message">{s.message}<button aria-label="Dismiss" onClick={()=>send('dismiss')}><X/></button></div>}
 {setup&&<footer>{step>0&&<button className="ghost" onClick={()=>{leave();setStep(step-1)}}><ArrowLeft/>Back</button>}<div className="grow"/>{step<5&&<button className="ghost" onClick={finish}>Set up later</button>}
 <button className="primary" onClick={()=>{if(step===5)finish();else{leave();setStep(step+1)}}}>{step===0?'Get started':step===5?'Finish setup':'Continue'}<ArrowRight/></button></footer>}</main>
 </div>
}
