import React, { useEffect, useState } from 'react'
import { createRoot } from 'react-dom/client'
import { authApi } from './api'
import { isSupabaseConfigured, supabase } from './supabase'
import './styles.css'

function App() {
  const [session, setSession] = useState(null)
  const [email, setEmail] = useState('')
  const [password, setPassword] = useState('')
  const [message, setMessage] = useState('')

  useEffect(() => {
    if (!supabase) return
    authApi.session().then(({ data }) => setSession(data.session))
    const { data: subscription } = authApi.onAuthStateChange((_event, nextSession) => setSession(nextSession))
    return () => subscription.subscription.unsubscribe()
  }, [])

  async function signIn(event) {
    event.preventDefault()
    setMessage('')
    const { error } = await authApi.signIn(email, password)
    setMessage(error ? error.message : 'Signed in. Admin permissions are enforced by Supabase.')
  }

  if (!isSupabaseConfigured) return <main><h1>PowerRun Industries</h1><p>Phase 1 foundation is installed, but Supabase is not configured.</p><p>Add <code>VITE_SUPABASE_URL</code> and <code>VITE_SUPABASE_ANON_KEY</code> locally or in Netlify, then redeploy.</p></main>
  if (!session) return <main><h1>PowerRun Industries</h1><h2>Admin sign in</h2><form onSubmit={signIn}><label>Email<input type="email" value={email} onChange={(e) => setEmail(e.target.value)} required /></label><label>Password<input type="password" value={password} onChange={(e) => setPassword(e.target.value)} required /></label><button>Sign in</button></form>{message && <p role="status">{message}</p>}<p>Credentials are managed only by Supabase Auth; none are stored in this application.</p></main>
  return <main><h1>PowerRun Industries</h1><p>Authenticated. The Phase 2 admin interface can use the completed category and product APIs in <code>src/api.js</code>.</p><button onClick={() => authApi.signOut()}>Sign out</button></main>
}

createRoot(document.getElementById('root')).render(<React.StrictMode><App /></React.StrictMode>)
