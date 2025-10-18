import { useState, useEffect, lazy, Suspense } from 'react';
import { Toaster } from "@/components/ui/toaster";
import { Toaster as Sonner } from "@/components/ui/sonner";
import { ClerkProvider, SignIn, SignedIn, SignedOut, useUser, useClerk } from "@clerk/clerk-react";
import { ThemeProvider } from "@/components/ThemeProvider";
import { TooltipProvider } from "@/components/ui/tooltip";
import { QueryClient, QueryClientProvider } from "@tanstack/react-query";
import { supabase } from "@/integrations/supabase/client";
import { LanguageProvider } from "@/contexts/LanguageContext";

// Eager load critical components
import Dashboard from "@/components/Dashboard";
import ActivationView from "@/components/ActivationView";

// Lazy load all other components for better performance
const SearchView = lazy(() => import("@/components/SearchView"));
const ReportsView = lazy(() => import("@/components/ReportsView"));
const SurveyFormView = lazy(() => import("@/components/SurveyFormView"));
const UserDetailView = lazy(() => import("@/components/UserDetailView"));
const UserManagementView = lazy(() => import("@/components/UserManagementView"));
const StatisticsView = lazy(() => import("@/components/StatisticsView"));
const SurveyView = lazy(() => import("@/components/SurveyView"));
const SettingsView = lazy(() => import("@/components/SettingsView"));
const QueryView = lazy(() => import("@/components/QueryView"));
const AboutView = lazy(() => import("@/components/AboutView"));
const BoothWiseView = lazy(() => import("@/components/BoothWiseView"));
const AddressWiseView = lazy(() => import("@/components/AddressWiseView"));
const HouseNumberWiseView = lazy(() => import("@/components/HouseNumberWiseView"));
const LastNameWiseView = lazy(() => import("@/components/LastNameWiseView"));
const PartyWorkerView = lazy(() => import("@/components/PartyWorkerView"));
const CasteWiseView = lazy(() => import("@/components/CasteWiseView"));
const FavourWiseView = lazy(() => import("@/components/FavourWiseView"));
const SocietyWiseView = lazy(() => import("@/components/SocietyWiseView"));
const NagarWiseView = lazy(() => import("@/components/NagarWiseView"));
const EducationWiseView = lazy(() => import("@/components/EducationWiseView"));
const ProfessionWiseView = lazy(() => import("@/components/ProfessionWiseView"));
const FamilyWiseView = lazy(() => import("@/components/FamilyWiseView"));
const FamilyVotingListView = lazy(() => import("@/components/FamilyVotingListView"));
const BoothManagementView = lazy(() => import("@/components/BoothManagementView"));
const CasteAllocationView = lazy(() => import('./components/CasteAllocationView 4'));
const EducationAllocationView = lazy(() => import('./components/EducationAllocationView'));
const ProfessionAllocationView = lazy(() => import('./components/ProfessionAllocationView'));
const ElectionManagementView = lazy(() => import('./components/ElectionManagementView'));
const SendMessageView = lazy(() => import('./components/SendMessageView'));
const PrabhagProblemsView = lazy(() => import('./components/PrabhagProblemsView'));

// Loading component
const LoadingFallback = () => (
  <div className="flex items-center justify-center min-h-screen bg-background">
    <div className="flex flex-col items-center gap-4">
      <div className="w-12 h-12 border-4 border-primary border-t-transparent rounded-full animate-spin"></div>
      <p className="text-sm text-muted-foreground">Loading...</p>
    </div>
  </div>
);
const queryClient = new QueryClient();

const PUBLISHABLE_KEY = import.meta.env.VITE_CLERK_PUBLISHABLE_KEY;

if (!PUBLISHABLE_KEY) {
  throw new Error("Missing Clerk Publishable Key");
}

interface User {
  name: string;
  mobile: string;
  email?: string;
}

type ViewType = 'login' | 'dashboard' | 'reports' | 'search' | 'userDetail' | 'userMgt' | 'statistics' | 'survey' | 'settings' | 'query' | 'about' | 'electionMgt' | 'boothMgt' | 'surveyForm' | 'boothwise' | 'addresswise' | 'lastnamewise' | 'partyworker' | 'castallocation' | 'educationallocation' | 'professionallocation' | 'castewise' | 'favourwise' | 'societywise' | 'nagarwise' | 'housenumberwise' | 'educationwise' | 'professionwise' | 'sendMessage' | 'prabhagProblems' | 'familywise' | 'familyVotingList';

const AppContent = () => {
  const { user } = useUser();
  const { signOut } = useClerk();
  const [isActivated, setIsActivated] = useState(sessionStorage.getItem('isActivated') === 'true');
  const [currentView, setCurrentView] = useState<ViewType>('dashboard');
  const [selectedSearch, setSelectedSearch] = useState<string>('');
  const [selectedVotersForSurvey, setSelectedVotersForSurvey] = useState<any[]>([]);
  const [contextualVoters, setContextualVoters] = useState<any[] | null>(null);

  const handleActivate = async () => {
    if (!user) return;

    try {
      const { error } = await supabase
        .from('admins')
        .upsert({
          name: user.fullName || 'Admin',
          mobile_number: user.primaryPhoneNumber?.phoneNumber || '',
          email: user.primaryEmailAddress?.emailAddress || null,
          last_login: new Date().toISOString()
        }, {
          onConflict: 'mobile_number'
        });

      if (error) throw error;

      sessionStorage.setItem('isActivated', 'true');
      setIsActivated(true);
    } catch (err) {
      console.error('Failed to store admin login:', err);
    }
  };

  const handleLogout = () => {
    sessionStorage.removeItem('isActivated');
    signOut();
  };

 const handleSearchSelect = (searchType: string) => {
  if (searchType === 'lastname') {
   setCurrentView('lastnamewise');
   return;
  }
  if (searchType === 'address') {
   setCurrentView('addresswise');
   return;
  }
  if (searchType === 'housenumber') {
   setCurrentView('housenumberwise');
   return;
  }
  if (searchType === 'booth') {
   setCurrentView('boothwise');
   return;
  }
  if (searchType === 'caste') {
    setCurrentView('castewise');
    return;
  }
  if (searchType === 'nagar') {
    setCurrentView('nagarwise');
    return;
  }
  if (searchType === 'favourwise') {
   setCurrentView('favourwise');
   return;
  }
  if (searchType === 'society') {
   setCurrentView('societywise');
   return;
  }
  if (searchType === 'education') {
    setCurrentView('educationwise');
    return;
  }
  if (searchType === 'profession') {
    setCurrentView('professionwise');
    return;
  }
  if (searchType === 'family') {
    setCurrentView('familywise');
    return;
  }
  if (searchType === 'family-voting-list') {
    setCurrentView('familyVotingList');
    return;
  }
  if (searchType === 'partyworker') {
   setCurrentView('partyworker');
      return;
    }
    if (searchType === 'userMgt') {
      setCurrentView('userMgt');
      return;
    }
    if (searchType === 'castallocation') {
      setCurrentView('castallocation');
      return;
    }
    if (searchType === 'educationallocation') {
      setCurrentView('educationallocation');
      return;
    }
    if (searchType === 'professionallocation') {
      setCurrentView('professionallocation');
      return;
    }
    if (searchType === 'sendMessage') {
      setCurrentView('search');
      setSelectedSearch(searchType);
      return;
    }
    if (searchType === 'prabhagProblems') {
      setCurrentView('prabhagProblems');
      return;
    }
    if (searchType === 'advanced-search') {
      setSelectedSearch(searchType);
      setCurrentView('search');
      return;
    }
    if (searchType === 'favour') {
      setCurrentView('search');
      setSelectedSearch(searchType);
    }
    if (searchType === 'name-wise-selection') {
      setCurrentView('search');
      setSelectedSearch(searchType);
    }
    setSelectedSearch(searchType);
    setCurrentView('search');
  };

  const handleViewSelect = (viewType: ViewType, data?: any) => {
    if (viewType === 'userDetail' && data) {
      setSelectedVotersForSurvey([data]); // Even for single view, wrap in array
    }
    setCurrentView(viewType);
  };

  const handleBackToDashboard = () => {
    setCurrentView('dashboard');
    setSelectedSearch('');
    setSelectedVotersForSurvey([]);
    setContextualVoters(null);
  };

  const handleBackToReports = () => {
    setCurrentView('reports');
    setSelectedSearch('');
    setSelectedVotersForSurvey([]);
    setContextualVoters(null);
  };

 // if (!isActivated) {
 //   return <ActivationView onActivate={handleActivate} />;
 // }

  return (
    <Suspense fallback={<LoadingFallback />}>
          {currentView === 'dashboard' && user && (
            <Dashboard 
              user={{ name: user.fullName || 'Admin', mobile: user.primaryPhoneNumber?.phoneNumber || '' }} 
              onSearchSelect={handleSearchSelect}
              onViewSelect={handleViewSelect}
              onLogout={handleLogout}
            />
          )}
          
          {currentView === 'reports' && (
            <ReportsView 
              onBack={handleBackToDashboard}
              onSearchSelect={handleSearchSelect}
            />
          )}

          {currentView === 'search' && (
            <SearchView 
              voters={contextualVoters}
              searchType={selectedSearch}
              onBack={() => {
                if (selectedSearch === 'booth-voters') {
                  setCurrentView('boothwise');
                } else if (selectedSearch === 'address-voters') {
                  setCurrentView('addresswise');
                } else if (selectedSearch === 'housenumber-voters') {
                  setCurrentView('housenumberwise');
                } else if (selectedSearch === 'lastname-voters') {
                  setCurrentView('lastnamewise');
                } else if (selectedSearch === 'caste-voters') {
                  setCurrentView('castewise');
                } else if (selectedSearch === 'nagar-voters') {
                  setCurrentView('nagarwise');
                } else if (selectedSearch === 'family-voters') {
                  setCurrentView('familywise');
                } else if (selectedSearch === 'castallocation-voters') {
                  setCurrentView('castallocation');
                } else if (selectedSearch === 'favour-voters') {
                  setCurrentView('favourwise');
                } else if (selectedSearch === 'society-voters') {
                  setCurrentView('societywise');
                } else if (selectedSearch === 'education-voters') {
                  setCurrentView('educationwise');
                } else if (selectedSearch === 'profession-voters') {
                  setCurrentView('professionwise');
                } else if (selectedSearch === 'favour') {
                  setCurrentView('electionMgt');
                } else if (selectedSearch === 'sendMessage') {
                  setCurrentView('electionMgt');
                } else if (selectedSearch === 'name-wise-selection') {
                  setCurrentView('survey');
                } else if (selectedSearch === 'voting-complete') {
                  setCurrentView('boothMgt');
                } else if (selectedSearch === 'voting-pending') {
                  setCurrentView('boothMgt');
                } else if (selectedSearch === 'advanced-search') {
                  setCurrentView('reports');
                } else {
                  setCurrentView('reports');
                }
                setContextualVoters(null);
              }}
              onVoterSelect={(voters, isMultiSelect) => {
                if (selectedSearch === 'name-wise-selection') { // This is the survey flow
                  const newVoters = Array.isArray(voters) ? voters : [voters];

                  // If we are coming from the "Add Member" button, selectedVotersForSurvey will have items.
                  if (selectedVotersForSurvey.length > 0) {
                    // Add new members, avoiding duplicates.
                    setSelectedVotersForSurvey(prev => [...prev, ...newVoters.filter(v => !prev.some(pv => pv.id === v.id))]);
                  } else {
                    // This is a new survey, so just set the selected voters.
                    setSelectedVotersForSurvey(newVoters);
                  }
                  setCurrentView('surveyForm');
                } else {
                  // For other searches, onVoterSelect gives a single voter object
                  handleViewSelect('userDetail', voters);
                }
              }}
            />
          )}

          {currentView === 'boothwise' && (
            <BoothWiseView 
              onBack={handleBackToReports}
              onBoothSelect={(_boothId, voters) => {
                setContextualVoters(voters);
                setSelectedSearch('booth-voters');
                setCurrentView('search');
              }}
            />
          )}

          {currentView === 'addresswise' && (
            <AddressWiseView 
              onBack={handleBackToReports}
              onAddressSelect={(_addressId, voters) => {
                setContextualVoters(voters);
                setSelectedSearch('address-voters');
                setCurrentView('search');
              }}
            />
          )}

          {currentView === 'housenumberwise' && (
            <HouseNumberWiseView 
              onBack={handleBackToReports}
              onHouseNumberSelect={(_houseNumber, voters) => {
                setContextualVoters(voters);
                setSelectedSearch('housenumber-voters');
                setCurrentView('search');
              }}
            />
          )}

          {currentView === 'lastnamewise' && (
            <LastNameWiseView
              onBack={handleBackToReports}
              onLastNameSelect={(_lastName, voters) => {
                setContextualVoters(voters);
                setSelectedSearch('lastname-voters');
                setCurrentView('search');
              }}
            />
          )}

          {currentView === 'castewise' && (
            <CasteWiseView
              onBack={handleBackToReports}
              onCasteSelect={(_caste, voters) => {
                setContextualVoters(voters);
                setSelectedSearch('caste-voters');
                setCurrentView('search');
              }}
            />
          )}

          {currentView === 'favourwise' && (
            <FavourWiseView
              onBack={handleBackToReports}
              onFavourSelect={(_favour, voters) => {
                setContextualVoters(voters);
                setSelectedSearch('favour-voters');
                setCurrentView('search');
              }}
            />
          )}

          {currentView === 'societywise' && (
            <SocietyWiseView
              onBack={handleBackToReports}
              onSocietySelect={(_society, voters) => {
                setContextualVoters(voters);
                setSelectedSearch('society-voters');
                setCurrentView('search');
              }}
            />
          )}

          {currentView === 'familywise' && (
            <FamilyWiseView
              onBack={handleBackToReports}
              onFamilySelect={(_houseNumber, voters) => {
                setContextualVoters(voters);
                setSelectedSearch('family-voters');
                setCurrentView('search');
              }}
            />
          )}

          {currentView === 'familyVotingList' && (
            <FamilyVotingListView
              onBack={() => setCurrentView('boothMgt')}
              onFamilySelect={(_familyId, voters) => {
                setContextualVoters(voters);
                setSelectedSearch('family-voters');
                setCurrentView('search');
              }}
            />
          )}

          {currentView === 'nagarwise' && (
            <NagarWiseView
              onBack={handleBackToReports}
              onNagarSelect={(_nagar, voters) => {
                setContextualVoters(voters);
                setSelectedSearch('nagar-voters');
                setCurrentView('search');
              }}
            />
          )}

          {currentView === 'educationwise' && (
            <EducationWiseView
              onBack={handleBackToReports}
              onEducationSelect={(_education, voters) => {
                setContextualVoters(voters);
                setSelectedSearch('education-voters');
                setCurrentView('search');
              }}
            />
          )}

          {currentView === 'professionwise' && (
            <ProfessionWiseView
              onBack={handleBackToReports}
              onProfessionSelect={(_profession, voters) => {
                setContextualVoters(voters);
                setSelectedSearch('profession-voters');
                setCurrentView('search');
              }}
            />
          )}


          {currentView === 'castallocation' && (
            <CasteAllocationView
              onBack={handleBackToDashboard}
            />
          )}

          {currentView === 'educationallocation' && (
            <EducationAllocationView
              onBack={handleBackToDashboard}
            />
          )}

          {currentView === 'professionallocation' && (
            <ProfessionAllocationView
              onBack={handleBackToDashboard}
            />
          )}

          {currentView === 'boothMgt' && (
            <BoothManagementView
              onBack={handleBackToDashboard}
              onSelect={handleSearchSelect}
            />
          )}

          {currentView === 'electionMgt' && (
            <ElectionManagementView
              onBack={handleBackToDashboard}
              onSelect={handleSearchSelect}
            />
          )}

          {currentView === 'prabhagProblems' && (
            <PrabhagProblemsView
              onBack={handleBackToDashboard}
            />
          )}

          {currentView === 'partyworker' && (
            <PartyWorkerView
              onBack={handleBackToReports}
            />
          )}

          {currentView === 'userDetail' && selectedVotersForSurvey.length > 0 && (
            <UserDetailView 
              voter={selectedVotersForSurvey[0]}
              onBack={() => setCurrentView(selectedSearch.includes('-voters') ? selectedSearch.replace('-voters', '') : 'search')}
            />
          )}

          {currentView === 'userMgt' && (
            <UserManagementView
              onBack={handleBackToDashboard}
              user={user}
            />
          )}

          {currentView === 'statistics' && (
            <StatisticsView 
              onBack={handleBackToDashboard}
            />
          )}

          {currentView === 'survey' && (
            <SurveyView 
              onBack={handleBackToDashboard}
              onSurveySelect={(surveyType) => {
                if (surveyType === 'name-wise-selection') {
                  setSelectedSearch(surveyType);
                  setCurrentView('search');
                } else {
                  setSelectedSearch(surveyType);
                  setCurrentView('surveyForm');
                }
              }}
            />
          )}

          {currentView === 'surveyForm' && (
            <SurveyFormView 
              onBack={() => setCurrentView('survey')}
              voters={selectedVotersForSurvey}
              onAddMember={() => {
                setSelectedSearch('name-wise-selection');
                setCurrentView('search');
              }}
            />
          )}

          {currentView === 'settings' && (
            <SettingsView 
              onBack={handleBackToDashboard}
            />
          )}

          {currentView === 'query' && (
            <QueryView 
              onBack={handleBackToDashboard}
            />
          )}

          {currentView === 'about' && (
            <AboutView 
              onBack={handleBackToDashboard}
            />
          )}
    </Suspense>
  );
}

const App = () => {
  return (
    <ClerkProvider publishableKey={PUBLISHABLE_KEY}>
      <QueryClientProvider client={queryClient}>
        <LanguageProvider>
          <ThemeProvider defaultTheme="system" storageKey="vite-ui-theme">
            <TooltipProvider>
              <Toaster />
              <Sonner />
              <SignedIn>
                <AppContent />
              </SignedIn>
              <SignedOut>
                <div className="flex items-center justify-center min-h-screen bg-background">
                  <SignIn />
                </div>
              </SignedOut>
            </TooltipProvider>
          </ThemeProvider>
        </LanguageProvider>
      </QueryClientProvider>
    </ClerkProvider>
  );
};

export default App;
