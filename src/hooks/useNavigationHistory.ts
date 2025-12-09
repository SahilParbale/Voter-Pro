import { useState, useEffect, useCallback, useRef } from 'react';

export type ViewType =
    | 'login'
    | 'dashboard'
    | 'reports'
    | 'search'
    | 'userDetail'
    | 'userMgt'
    | 'statistics'
    | 'duplicateVotersList'
    | 'survey'
    | 'settings'
    | 'query'
    | 'about'
    | 'electionMgt'
    | 'boothMgt'
    | 'surveyForm'
    | 'boothwise'
    | 'addresswise'
    | 'lastnamewise'
    | 'partyworker'
    | 'castallocation'
    | 'educationallocation'
    | 'professionallocation'
    | 'castewise'
    | 'favourwise'
    | 'societywise'
    | 'nagarwise'
    | 'housenumberwise'
    | 'educationwise'
    | 'professionwise'
    | 'sendMessage'
    | 'prabhagProblems'
    | 'familywise'
    | 'familyVotingList'
    | 'familySlip'
    | 'familymemberslip'
    | 'specialVotersList'
    | 'partyWorkerList'
    | 'partyWorkerDetail'
    | 'favourallocation'
    | 'caste-favour-allocation'
    | 'vote-completion-stats'
    | 'map';

export interface NavigationState {
    view: ViewType;
    data?: any;
}

interface UseNavigationHistoryReturn {
    currentView: ViewType;
    currentData: any;
    navigate: (view: ViewType, data?: any) => void;
    goBack: () => void;
    canGoBack: boolean;
}

/**
 * Custom hook to manage navigation history with browser History API integration.
 * This enables proper back button behavior on mobile devices and in APK.
 */
export const useNavigationHistory = (initialView: ViewType = 'dashboard'): UseNavigationHistoryReturn => {
    const [currentState, setCurrentState] = useState<NavigationState>({
        view: initialView,
        data: undefined,
    });

    // Track if we're handling a popstate event to prevent duplicate pushes
    const isHandlingPopState = useRef(false);

    // Track if initial state has been set
    const isInitialized = useRef(false);

    // Initialize history with the initial view
    useEffect(() => {
        if (!isInitialized.current) {
            isInitialized.current = true;

            // Check if there's already a state in history (e.g., page reload)
            const existingState = window.history.state as NavigationState | null;

            if (existingState && existingState.view) {
                // Restore from existing history state
                setCurrentState(existingState);
            } else {
                // Set initial state
                const initialState: NavigationState = { view: initialView };
                window.history.replaceState(initialState, '', '');
                setCurrentState(initialState);
            }
        }
    }, [initialView]);

    // Handle browser back/forward button
    useEffect(() => {
        const handlePopState = (event: PopStateEvent) => {
            isHandlingPopState.current = true;

            const state = event.state as NavigationState | null;

            if (state && state.view) {
                setCurrentState(state);
            } else {
                // If no state, go to dashboard
                setCurrentState({ view: 'dashboard' });
            }

            // Reset flag after a short delay
            setTimeout(() => {
                isHandlingPopState.current = false;
            }, 100);
        };

        window.addEventListener('popstate', handlePopState);

        return () => {
            window.removeEventListener('popstate', handlePopState);
        };
    }, []);

    /**
     * Navigate to a new view
     */
    const navigate = useCallback((view: ViewType, data?: any) => {
        // Don't push if we're handling a popstate event
        if (isHandlingPopState.current) {
            return;
        }

        const newState: NavigationState = { view, data };

        // Only push to history if it's a different view or different data
        const isDifferent =
            currentState.view !== view ||
            JSON.stringify(currentState.data) !== JSON.stringify(data);

        if (isDifferent) {
            window.history.pushState(newState, '', '');
            setCurrentState(newState);
        }
    }, [currentState]);

    /**
     * Go back to previous view
     */
    const goBack = useCallback(() => {
        // Use browser's back functionality
        window.history.back();
    }, []);

    /**
     * Check if we can go back (more than one entry in history)
     */
    const canGoBack = window.history.length > 1;

    return {
        currentView: currentState.view,
        currentData: currentState.data,
        navigate,
        goBack,
        canGoBack,
    };
};
