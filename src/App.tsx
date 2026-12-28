import {useEffect,useState} from 'react'
import {invoke} from '@tauri-apps/api/core'
export function App(){
 const [mic,setMic]=useState('')
 useEffect(()=>{invoke<string>('native',{request:'{}'}).then(setMic)},[])
 return <main style={{color:'white',padding:60,fontFamily:'system-ui'}}><h1>VOX</h1><p>{mic}</p></main>
}
