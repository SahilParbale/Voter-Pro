import { useState, useEffect, useRef } from 'react';
import { toast } from '@/hooks/use-toast';

// Type declarations for Web Speech API
declare global {
  interface Window {
    SpeechRecognition: new () => SpeechRecognition;
    webkitSpeechRecognition: new () => SpeechRecognition;
  }
}

interface SpeechRecognition extends EventTarget {
  continuous: boolean;
  lang: string;
  interimResults: boolean;
  maxAlternatives: number;
  start(): void;
  stop(): void;
  abort(): void;
  onstart: ((this: SpeechRecognition, ev: Event) => any) | null;
  onend: ((this: SpeechRecognition, ev: Event) => any) | null;
  onerror: ((this: SpeechRecognition, ev: SpeechRecognitionErrorEvent) => any) | null;
  onresult: ((this: SpeechRecognition, ev: SpeechRecognitionEvent) => any) | null;
}

interface SpeechRecognitionEvent extends Event {
  resultIndex: number;
  results: SpeechRecognitionResultList;
}

interface SpeechRecognitionErrorEvent extends Event {
  error: string;
  message: string;
}

interface SpeechRecognitionResultList {
  length: number;
  item(index: number): SpeechRecognitionResult;
  [index: number]: SpeechRecognitionResult;
}

interface SpeechRecognitionResult {
  length: number;
  item(index: number): SpeechRecognitionAlternative;
  [index: number]: SpeechRecognitionAlternative;
  isFinal: boolean;
}

interface SpeechRecognitionAlternative {
  transcript: string;
  confidence: number;
}

interface UseVoiceRecognitionOptions {
  onTranscript?: (transcript: string) => void;
  onStart?: () => void;
  onStop?: () => void;
  lang?: string;
}

export const useVoiceRecognition = ({
  onTranscript,
  onStart,
  onStop,
  lang = 'en-US',
  continuous = false // Changed to false - no auto-restart, user must click to start again
}: UseVoiceRecognitionOptions & { continuous?: boolean }) => {
  const [isListening, setIsListening] = useState(false);
  const [isSupported, setIsSupported] = useState(false);
  const recognitionRef = useRef<SpeechRecognition | null>(null);
  const transcriptRef = useRef('');
  const isManualStopRef = useRef(false);
  const restartTimeoutRef = useRef<NodeJS.Timeout | null>(null);

  // Refs for callbacks to avoid re-initializing effect on render
  const onTranscriptRef = useRef(onTranscript);
  const onStartRef = useRef(onStart);
  const onStopRef = useRef(onStop);

  // Update refs on every render
  useEffect(() => {
    onTranscriptRef.current = onTranscript;
    onStartRef.current = onStart;
    onStopRef.current = onStop;
  });

  useEffect(() => {
    if (typeof window === 'undefined') return;

    const SpeechRecognition = window.SpeechRecognition || window.webkitSpeechRecognition;
    if (!SpeechRecognition) {
      setIsSupported(false);
      return;
    }

    setIsSupported(true);
    const recognition = new SpeechRecognition();

    // Configuration for smooth mobile operation
    recognition.continuous = continuous; // Use the prop
    recognition.interimResults = true; // Enable for real-time feedback
    recognition.lang = lang || 'en-US';
    recognition.maxAlternatives = 1;

    recognition.onstart = () => {
      setIsListening(true);
      isManualStopRef.current = false;
      onStartRef.current?.();
    };

    recognition.onend = () => {
      // If we are going to auto-restart, we want to keep the UI in "listening" state
      // so it doesn't flash "Click to start" and then back to "Listening..."
      const shouldAutoRestart = continuous && !isManualStopRef.current;

      if (!shouldAutoRestart) {
        setIsListening(false);
      }

      // Clear any existing restart timeout
      if (restartTimeoutRef.current) {
        clearTimeout(restartTimeoutRef.current);
      }

      // Auto-restart logic
      if (shouldAutoRestart) {
        // We are restarting, so DO NOT call onStop() here.
        // Just schedule the restart.
        restartTimeoutRef.current = setTimeout(() => {
          if (recognitionRef.current) {
            // Note: isListening is likely still true here because we didn't set it to false above
            // This is intentional to keep the UI stable.
            try {
              recognitionRef.current.start();
            } catch (error) {
              console.error('Failed to restart recognition:', error);
              // If restart fails, THEN we must set isListening to false to reflect reality
              setIsListening(false);
            }
          }
        }, 300); // Reduced delay for faster restart
      } else {
        // genuinely stopped
        onStopRef.current?.();
      }
    };

    recognition.onerror = (event: any) => {
      // Note: We do NOT set isListening(false) here immediately, 
      // we let onend handle the cleanup and restart logic.

      const error = event.error;
      console.error('Speech recognition error:', error);

      if (error === 'not-allowed' || error === 'service-not-allowed') {
        // Permission denied - this is a hard stop
        isManualStopRef.current = true;
        // We will let onend handle the state update to false
        toast({
          title: 'Microphone Permission Denied',
          description: 'Please allow microphone access to use voice search.',
          variant: 'destructive',
        });
      } else if (error === 'no-speech') {
        // No speech detected - ignore, let it restart if continuous
        // Do nothing, onend will trigger restart
        // However, sometimes onend doesn't fire reliably after no-speech on some browsers
        // So we can force a restart here if we are in continuous mode
        if (continuous && !isManualStopRef.current) {
          // We can rely on onend, but to be safe against browser quirks:
          // If onend doesn't fire within a short time, we might be stuck.
          // But usually onend fires. Let's just log it.
          console.log('No speech detected, waiting for auto-restart...');
        }
      } else if (error === 'aborted') {
        // Aborted - likely manual stop or system action
        // If manual stop, isManualStopRef is already true
      } else if (error === 'network') {
        // Network error - common on mobile
        // We want to try to restart, so don't set manual stop
        toast({
          title: 'Network Issue',
          description: 'Voice recognition reconnecting...',
          duration: 2000,
        });
      } else {
        // Other errors
        console.error('Speech recognition error:', error);
        // Don't show toast for every error to avoid spamming
        // But ensure we don't get stuck in a loop if it's a persistent error
        // For now, let's allow restart
      }
    };

    recognition.onresult = (event: any) => {
      let finalTranscript = '';

      for (let i = event.resultIndex; i < event.results.length; i++) {
        const result = event.results[i];
        const transcript = result[0]?.transcript || '';

        if (result.isFinal) {
          finalTranscript += transcript + ' ';
        }
      }

      // Update the ref with the latest transcript
      if (finalTranscript.trim()) {
        transcriptRef.current = (transcriptRef.current + ' ' + finalTranscript).trim();
      }

      const fullTranscript = transcriptRef.current;
      if (fullTranscript && onTranscriptRef.current) {
        onTranscriptRef.current(fullTranscript);
      }
    };

    recognitionRef.current = recognition;

    return () => {
      // Cleanup
      if (restartTimeoutRef.current) {
        clearTimeout(restartTimeoutRef.current);
      }

      if (recognitionRef.current) {
        try {
          recognitionRef.current.stop();
        } catch (e) {
          // Ignore errors during cleanup
        }
      }
    };
  }, [lang, continuous]);

  const start = () => {
    if (!recognitionRef.current) {
      toast({
        title: 'Voice Not Supported',
        description: 'Speech recognition is not supported in this browser.',
        variant: 'destructive',
      });
      return;
    }

    // If already listening, don't start again
    if (isListening) return;

    transcriptRef.current = '';
    isManualStopRef.current = false;

    // Clear any pending restart timeout
    if (restartTimeoutRef.current) {
      clearTimeout(restartTimeoutRef.current);
      restartTimeoutRef.current = null;
    }

    try {
      recognitionRef.current.start();
    } catch (error: any) {
      if (error.name === 'InvalidStateError') {
        // Already running or in invalid state - try to stop and restart
        try {
          recognitionRef.current.stop();
          setTimeout(() => {
            if (recognitionRef.current && !isListening) {
              try {
                recognitionRef.current.start();
              } catch (e: any) {
                console.error('Failed to restart recognition:', e);
                toast({
                  title: 'Voice Error',
                  description: 'Could not start voice recognition. Please try again.',
                  variant: 'destructive',
                });
              }
            }
          }, 200);
        } catch (stopError) {
          console.error('Error stopping recognition:', stopError);
        }
        return;
      }
      console.error('Failed to start voice recognition:', error);
      toast({
        title: 'Voice Error',
        description: 'Could not start voice recognition. Please check microphone permissions.',
        variant: 'destructive',
      });
    }
  };

  const stop = () => {
    if (!recognitionRef.current) return;

    // Mark as manual stop to prevent auto-restart
    isManualStopRef.current = true;

    // Explicitly set listening to false immediately because onend might have already fired
    // (if we were in the "fake listening" state between restarts)
    setIsListening(false);

    // Clear any pending restart timeout
    if (restartTimeoutRef.current) {
      clearTimeout(restartTimeoutRef.current);
      restartTimeoutRef.current = null;
    }

    try {
      recognitionRef.current.stop();
    } catch (error) {
      console.error('Failed to stop voice recognition:', error);
    }
  };

  return {
    isListening,
    isSupported,
    start,
    stop,
  };
};
