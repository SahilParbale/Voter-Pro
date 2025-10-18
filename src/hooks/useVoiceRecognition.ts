import { useState, useEffect, useRef } from 'react';
import { toast } from '@/hooks/use-toast';

interface VoiceRecognitionOptions {
  onStart?: () => void;
  onEnd?: () => void;
  onResult?: (transcript: string) => void;
  onInterimResult?: (transcript: string) => void;
  lang?: string;
}

export const useVoiceRecognition = (options: VoiceRecognitionOptions) => {
  const { onStart, onEnd, onResult, onInterimResult, lang = 'en-US' } = options;
  const [isListening, setIsListening] = useState(false);
  const recognitionRef = useRef<SpeechRecognition | null>(null);

  useEffect(() => {
    if (typeof window === 'undefined') return;

    const SpeechRecognition = window.SpeechRecognition || window.webkitSpeechRecognition;
    if (!SpeechRecognition) {
      console.warn('Speech recognition not supported in this browser.');
      return;
    }

    const recognition = new SpeechRecognition();
    recognition.continuous = false;
    recognition.lang = lang || 'en-IN'; // Changed to en-IN for better Indian names recognition
    recognition.interimResults = true;
    recognition.maxAlternatives = 5; // Increased for better accuracy options

    recognition.onstart = () => {
      setIsListening(true);
      onStart?.();
    };

    recognition.onend = () => {
      setIsListening(false);
      onEnd?.();
    };

    recognition.onerror = (event: any) => {
      let description = `Could not start voice recognition: ${event.error}`;
      // Provide a more helpful message for common permission-related errors.
      if (event.error === 'not-allowed' || event.error === 'service-not-allowed') {
        description = 'Microphone access was denied. Please allow microphone permissions in your browser settings to use voice search.';
      }
      console.error('Speech recognition error:', event.error);
      toast({ title: 'Voice Error', description, variant: 'destructive' });
      setIsListening(false);
      onEnd?.(); // Ensure onEnd is called on error as well
    };

    recognition.onresult = (event: any) => {
      let finalTranscript = '';
      let interimTranscript = '';

      for (let i = event.resultIndex; i < event.results.length; ++i) {
        if (event.results[i].isFinal) {
          finalTranscript += event.results[i][0].transcript;
        } else {
          interimTranscript += event.results[i][0].transcript;
        }
      }

      if (onInterimResult && interimTranscript) {
        onInterimResult(interimTranscript);
      }
      if (onResult && finalTranscript) {
        onResult(finalTranscript);
      }
    };

    recognitionRef.current = recognition;

    return () => {
      recognition.stop();
    };
  }, [lang, onStart, onEnd, onResult, onInterimResult]);

  const startListening = () => {
    if (recognitionRef.current && !isListening) {
      recognitionRef.current.start();
    }
  };

  const stopListening = () => {
    if (recognitionRef.current && isListening) {
      recognitionRef.current.stop();
    }
  };

  return {
    isListening,
    startListening,
    stopListening,
    isSupported: !!recognitionRef.current,
  };
};