import { useQuery } from '@tanstack/react-query'
import { useState } from 'react'

import {
  AlertDialog,
  AlertDialogContent,
  AlertDialogFooter,
  AlertDialogHeader,
  AlertDialogTitle,
} from '@/components/ui/alert-dialog'
import { Button } from '@/components/ui/button'
import { RichContent } from '@/components/rich-content'
import { getNotice } from '@/lib/api'

const STORAGE_KEY = 'notice_confirmed_content'

function readConfirmed(): string {
  try {
    return localStorage.getItem(STORAGE_KEY) ?? ''
  } catch {
    return ''
  }
}

/**
 * Blocking announcement dialog: opens on page load whenever the system
 * notice is non-empty and has not been confirmed (per browser) yet.
 * Cannot be dismissed by Esc or outside click, only by the confirm button.
 */
export function NoticeGate() {
  const [confirmed, setConfirmed] = useState<string>(readConfirmed)
  const { data } = useQuery({
    queryKey: ['notice-gate'],
    queryFn: () => getNotice(),
    staleTime: 0,
  })

  const notice = data?.success ? (data.data || '').trim() : ''
  const open = notice !== '' && notice !== confirmed

  const confirm = () => {
    try {
      localStorage.setItem(STORAGE_KEY, notice)
    } catch {
      /* ignore */
    }
    setConfirmed(notice)
  }

  return (
    <AlertDialog open={open} onOpenChange={() => {}}>
      <AlertDialogContent>
        <AlertDialogHeader>
          <AlertDialogTitle>系统公告</AlertDialogTitle>
        </AlertDialogHeader>
        <div className='max-h-[60vh] overflow-y-auto text-sm'>
          <RichContent breaks content={notice} />
        </div>
        <AlertDialogFooter>
          <Button onClick={confirm}>我已知晓</Button>
        </AlertDialogFooter>
      </AlertDialogContent>
    </AlertDialog>
  )
}
