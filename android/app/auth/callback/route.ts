import { createClient } from '@/lib/supabase/server';
import { NextResponse } from 'next/server';

export async function GET(request: Request) {
  const requestUrl = new URL(request.url);
  const code = requestUrl.searchParams.get('code');
  const origin = requestUrl.origin;

  if (code) {
    const supabase = await createClient();
    await supabase.auth.exchangeCodeForSession(code);
  }

  return NextResponse.redirect(`${origin}/`);
}
```

5. **Sauvegardez**

---

## ✅ VÉRIFICATION FINALE

Votre structure de projet doit maintenant ressembler à ça :
```
burki-arena/
├── app/
│   └── auth/
│       └── callback/
│           └── route.ts ✅
├── lib/
│   ├── supabase/
│   │   ├── client.ts ✅
│   │   └── server.ts ✅
│   ├── services/
│   │   ├── auth.service.ts ✅
│   │   └── prompts.service.ts ✅
│   └── types/
│       └── database.types.ts ✅
├── middleware.ts ✅
├── .env.local ✅
└── package.json