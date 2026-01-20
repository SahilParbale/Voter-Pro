import { useState, useEffect, lazy, Suspense } from 'react';
import { Toaster } from "@/components/ui/toaster";
import { toast } from "@/hooks/use-toast";
import { Toaster as Sonner } from "@/components/ui/sonner";
import { AuthProvider, useAuth } from "@/contexts/AuthContext";
import Login from "@/components/Login";
import { ThemeProvider } from "@/components/ThemeProvider";
import { TooltipProvider } from "@/components/ui/tooltip";
import { QueryClient, QueryClientProvider } from "@tanstack/react-query";
import { supabase } from "@/integrations/supabase/client";
import { LanguageProvider } from "@/contexts/LanguageContext";
import SplashScreen from "@/components/SplashScreen";
import { useNavigationHistory, ViewType } from "@/hooks/useNavigationHistory";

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
const AddressWiseView = lazy(() => import("@/components/AddressWiseView"));
const HouseNumberWiseView = lazy(() => import("@/components/HouseNumberWiseView"));
const LastNameWiseView = lazy(() => import("@/components/LastNameWiseView"));

const CasteWiseView = lazy(() => import("@/components/CasteWiseView"));

const SocietyWiseView = lazy(() => import("@/components/SocietyWiseView"));
const NagarWiseView = lazy(() => import("@/components/NagarWiseView"));
const EducationWiseView = lazy(() => import("@/components/EducationWiseView"));
const ProfessionWiseView = lazy(() => import("@/components/ProfessionWiseView"));
const FamilyWiseView = lazy(() => import("@/components/FamilyWiseView"));
const FamilySlipView = lazy(() => import("@/components/FamilySlipView"));
const FamilyVotingListView = lazy(() => import("@/components/FamilyVotingListView"));
const FamilyMemberSlipView = lazy(() => import("@/components/FamilyMemberSlipView"));
const DuplicateVotersView = lazy(() => import("@/components/DuplicateVotersView"));
const SpecialVotersView = lazy(() => import("@/components/SpecialVotersView"));



const AddFamilyMemberModal = lazy(() => import('./components/AddFamilyMemberModal').then(module => ({ default: module.AddFamilyMemberModal })));
const WardMap = lazy(() => import('./components/WardMap'));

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




interface User {
  name: string;
  mobile: string;
  email?: string;
}

const AppContent = () => {
  const { user, logout, isLoading } = useAuth();
  const [isActivated, setIsActivated] = useState(sessionStorage.getItem('isActivated') === 'true');

  // Use navigation history hook for proper back button support
  const { currentView, currentData, navigate, goBack } = useNavigationHistory('dashboard');

  const [selectedSearch, setSelectedSearch] = useState<string>('');
  const [selectedVotersForSurvey, setSelectedVotersForSurvey] = useState<any[]>([]);

  const [contextualVoters, setContextualVoters] = useState<any[] | null>(null);
  const [isAddMemberMode, setIsAddMemberMode] = useState(false);
  const [showSplash, setShowSplash] = useState(true);

  useEffect(() => {
    const timer = setTimeout(() => {
      setShowSplash(false);
    }, 3000);

    return () => clearTimeout(timer);
  }, []);

  const handleAddMembersToFamily = async (newVoters: any[]) => {
    if (!contextualVoters || contextualVoters.length === 0) return;

    const referenceVoter = contextualVoters[0];
    const updates = {
      house_number: referenceVoter.house_number,
      part_no: referenceVoter.part_no,
      section_no: referenceVoter.section_no,
      v_address: referenceVoter.v_address,
      booth_address: referenceVoter.booth_address,
      nagar: referenceVoter.nagar,
      society: referenceVoter.society,
      // We might want to update other fields to ensure they show up in the same group
      // but these are the main ones used for grouping in FamilyWiseView
    };

    try {
      const { error } = await supabase
        .from('voters')
        .update(updates)
        .in('id', newVoters.map(v => v.id));

      if (error) throw error;

      setContextualVoters(prev => {
        if (!prev) return newVoters;
        const existingIds = new Set(prev.map(v => v.id));
        const votersToAdd = newVoters.filter(v => !existingIds.has(v.id));

        // Update the local objects with the new values so they display correctly immediately
        const updatedVotersToAdd = votersToAdd.map(v => ({ ...v, ...updates }));

        if (updatedVotersToAdd.length > 0) {
          toast({
            title: 'Members Added',
            description: `${updatedVotersToAdd.length} member(s) have been added to the family.`,
          });
        }
        return [...prev, ...updatedVotersToAdd];
      });
    } catch (err) {
      console.error('Failed to add members:', err);
      toast({
        title: 'Error',
        description: 'Failed to add members to the family.',
        variant: 'destructive',
      });
    }
    setIsAddMemberMode(false);
  };

  const handleDeleteMembersFromFamily = async (voterIds: string[]) => {
    try {
      // To "remove" from family, we clear the house number (or set to a generic/null value)
      // We'll set it to null for now, assuming the DB allows it, or empty string if not.
      // Based on types.ts, house_number is string | null.
      const { error } = await supabase
        .from('voters')
        .update({ house_number: null })
        .in('id', voterIds);

      if (error) throw error;

      setContextualVoters(prev => {
        if (!prev) return null;
        return prev.filter(v => !voterIds.includes(v.id));
      });

      toast({
        title: 'Members Removed',
        description: 'Selected members have been removed from the family.',
      });
    } catch (err) {
      console.error('Failed to remove members:', err);
      toast({
        title: 'Error',
        description: 'Failed to remove members from the family.',
        variant: 'destructive',
      });
    }
  };



  const handleLogout = () => {
    sessionStorage.removeItem('isActivated');
    logout();
  };

  const handleSearchSelect = (searchType: string) => {
    console.log(searchType);
    if (searchType === 'lastname') {
      navigate('lastnamewise');
      return;
    }
    if (searchType === 'address') {
      navigate('addresswise');
      return;
    }
    if (searchType === 'housenumber') {
      navigate('housenumberwise');
      return;
    }
    if (searchType === 'caste') {
      navigate('castewise');
      return;
    }
    if (searchType === 'nagar') {
      navigate('nagarwise');
      return;
    }

    if (searchType === 'society') {
      navigate('societywise');
      return;
    }
    if (searchType === 'education') {
      navigate('educationwise');
      return;
    }
    if (searchType === 'profession') {
      navigate('professionwise');
      return;
    }
    if (searchType === 'family') {
      navigate('familywise');
      return;
    }
    if (searchType === 'family-slip') {
      navigate('familySlip');
      return;
    }
    if (searchType === 'family-voting-list') {
      navigate('familyVotingList');
      return;
    }
    if (searchType === 'duplicate-voters-list') {
      navigate('duplicateVotersList');
      return;
    }
    if (searchType === 'special-voters-list') {
      navigate('specialVotersList');
      return;
    }
    if (searchType === 'special-voter-selection') {
      setSelectedSearch(searchType);
      navigate('search');
      return;
    }



    if (searchType === 'familymemberslip') {
      navigate('familymemberslip');
      return;
    }

    if (searchType === 'userMgt') {
      navigate('userMgt');
      return;
    }





    if (searchType === 'advanced-search') {
      setSelectedSearch(searchType);
      navigate('search');
      return;
    }





    if (searchType === 'name-wise-selection') {
      navigate('search');
      setSelectedSearch(searchType);
      return;
    }
    if (searchType === 'map') {
      navigate('map');
      return;
    }
    setSelectedSearch(searchType);
    navigate('search');
  };

  const handleViewSelect = (viewType: ViewType, data?: any) => {
    if (viewType === 'userDetail' && data) {
      setSelectedVotersForSurvey([data]); // Even for single view, wrap in array
    }
    navigate(viewType);
  };

  const handleBackToDashboard = () => {
    setSelectedSearch('');
    setSelectedVotersForSurvey([]);
    setContextualVoters(null);
    goBack();
  };

  const handleBackToReports = () => {
    setSelectedSearch('');
    setSelectedVotersForSurvey([]);
    setContextualVoters(null);
    goBack();
  };

  // if (!isActivated) {
  //   return <ActivationView onActivate={handleActivate} />;
  // }

  return (
    <>
      {showSplash && <SplashScreen />}
      <Suspense fallback={<LoadingFallback />}>
        {/* Main Content Area */}
        <div className="pb-20">
          {currentView === 'dashboard' && user && (
            <Dashboard
              user={{ name: user.name || 'Admin', mobile: user.mobile_number || '' }}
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
              setContextualVoters(null);
              goBack();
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
                navigate('surveyForm');
              } else {
                // For other searches, onVoterSelect gives a single voter object
                handleViewSelect('userDetail', voters);
              }
            }}
            onSpecialVoterAdd={async (voter) => {
              try {
                const { error } = await supabase
                  .from('voters')
                  .update({ is_special: true } as any)
                  .eq('id', voter.id);

                if (error) throw error;

                toast({
                  title: "Success",
                  description: "Voter added to special list",
                });
                goBack(); // Go back to Special Voters List
              } catch (err) {
                console.error('Error adding special voter:', err);
                toast({
                  title: "Error",
                  description: "Failed to add voter",
                  variant: "destructive"
                });
              }
            }}

            onAddMember={() => setIsAddMemberMode(true)}
            onFamilyChange={(updatedVoters) => setContextualVoters(updatedVoters)}
            onDeleteMembers={handleDeleteMembersFromFamily}
          />
        )}



        {currentView === 'addresswise' && (
          <AddressWiseView
            onBack={handleBackToReports}
            onAddressSelect={(_addressId, voters) => {
              setContextualVoters(voters);
              setSelectedSearch('address-voters');
              navigate('search');
            }}
          />
        )}

        {currentView === 'housenumberwise' && (
          <HouseNumberWiseView
            onBack={handleBackToReports}
            onHouseNumberSelect={(_houseNumber, voters) => {
              setContextualVoters(voters);
              setSelectedSearch('housenumber-voters');
              navigate('search');
            }}
          />
        )}

        {currentView === 'lastnamewise' && (
          <LastNameWiseView
            onBack={handleBackToReports}
            onLastNameSelect={(_lastName, voters) => {
              setContextualVoters(voters);
              setSelectedSearch('lastname-voters');
              navigate('search');
            }}
          />
        )}

        {currentView === 'castewise' && (
          <CasteWiseView
            onBack={handleBackToReports}
            onCasteSelect={(caste, voters) => {
              // Always pass the voters (can be empty for large categories)
              setContextualVoters(voters);
              setSelectedSearch('caste-voters');
              navigate('search');
            }}
          />
        )}



        {currentView === 'societywise' && (
          <SocietyWiseView
            onBack={handleBackToReports}
            onSocietySelect={(_society, voters) => {
              setContextualVoters(voters);
              setSelectedSearch('society-voters');
              navigate('search');
            }}
          />
        )}

        {currentView === 'familywise' && (
          <FamilyWiseView
            onBack={handleBackToReports}
            onFamilySelect={(_houseNumber, voters) => {
              setContextualVoters(voters);
              setSelectedSearch('family-voters');
              navigate('search');
            }}
          />
        )}


        {currentView === 'familySlip' && (
          <FamilySlipView
            onBack={handleBackToDashboard}
          />
        )}

        {currentView === 'familyVotingList' && (
          <FamilyVotingListView
            onBack={() => goBack()}
            onFamilySelect={(_familyId, voters) => {
              setContextualVoters(voters);
              setSelectedSearch('family-voters');
              navigate('search');
            }}
          />
        )}

        {currentView === 'familymemberslip' && (
          <FamilyMemberSlipView
            onBack={handleBackToReports}
          />
        )}

        {currentView === 'nagarwise' && (
          <NagarWiseView
            onBack={handleBackToReports}
            onNagarSelect={(_nagar, voters) => {
              setContextualVoters(voters);
              setSelectedSearch('nagar-voters');
              navigate('search');
            }}
          />
        )}

        {currentView === 'educationwise' && (
          <EducationWiseView
            onBack={handleBackToReports}
            onEducationSelect={(_education, voters) => {
              setContextualVoters(voters);
              setSelectedSearch('education-voters');
              navigate('search');
            }}
          />
        )}

        {currentView === 'professionwise' && (
          <ProfessionWiseView
            onBack={handleBackToReports}
            onProfessionSelect={(_profession, voters) => {
              setContextualVoters(voters);
              setSelectedSearch('profession-voters');
              navigate('search');
            }}
          />
        )}






        {currentView === 'duplicateVotersList' && (
          <DuplicateVotersView
            onBack={() => goBack()}
            onViewVotingComplete={() => {
              setSelectedSearch('voting-complete');
              navigate('search');
            }}
          />
        )}

        {currentView === 'specialVotersList' && (
          <SpecialVotersView
            onBack={() => goBack()}
            onAddVoter={() => {
              setSelectedSearch('special-voter-selection');
              navigate('search');
            }}
          />
        )}













        {currentView === 'userDetail' && selectedVotersForSurvey.length > 0 && (
          <UserDetailView
            voter={selectedVotersForSurvey[0]}
            onBack={() => goBack()}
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
                navigate('search');
              } else {
                setSelectedSearch(surveyType);
                navigate('surveyForm');
              }
            }}
          />
        )}

        {currentView === 'surveyForm' && (
          <SurveyFormView
            onBack={() => goBack()}
            voters={selectedVotersForSurvey}
            onAddMember={() => {
              setSelectedSearch('name-wise-selection');
              navigate('search');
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

        {currentView === 'map' && (
          <WardMap
            onBack={handleBackToDashboard}
          />
        )}

        {currentView === 'about' && (
          <AboutView
            onBack={handleBackToDashboard}
          />
        )}
        <AddFamilyMemberModal
          isOpen={isAddMemberMode}
          onClose={() => setIsAddMemberMode(false)}
          onAddMembers={handleAddMembersToFamily}
        />
        </div>
        
        {/* Bottom Navigation Bar */}
        <div className="fixed bottom-0 left-0 right-0 bg-background border-t border-border z-50">
          <div className="flex justify-around items-center p-2 bg-white/90 backdrop-blur-md">
            {[
              { id: 'dashboard', icon: '/brand logo.png', label: 'Home' },
              { id: 'reports', icon: '/report.png', label: 'Reports' },
              { id: 'statistics', icon: '/Statistic logo.png', label: 'Stats' },
              { id: 'userMgt', icon: '/user%20mgt%20logo.png', label: 'Users' },
              { id: 'settings', icon: '/Setting logo.jpeg', label: 'Settings' }
            ].map((item) => {
              const isActive = currentView === item.id;
              
              return (
                <button
                  key={item.id}
                  className={`flex flex-col items-center justify-center h-14 w-16 rounded-xl ${
                    isActive 
                      ? 'bg-primary text-white' 
                      : 'text-muted-foreground hover:bg-secondary'
                  }`}
                  onClick={() => navigate(item.id as ViewType)}
                >
                  <img 
                    src={item.icon} 
                    alt={item.label}
                    className="w-6 h-6 mb-1 object-contain"
                    style={{ filter: item.id === 'dashboard' && isActive ? 'brightness(0) invert(1)' : 'none' }}
                  />
                  <span className="text-xs font-medium">{item.label}</span>
                </button>
              );
            })}
          </div>
        </div>
      </Suspense>
    </>
  );
}

const App = () => {
  return (
    <AuthProvider>
      <QueryClientProvider client={queryClient}>
        <LanguageProvider>
          <ThemeProvider defaultTheme="light" storageKey="vite-ui-theme">
            <TooltipProvider>
              <Toaster />
              <Sonner />
              <AuthWrapper />
            </TooltipProvider>
          </ThemeProvider>
        </LanguageProvider>
      </QueryClientProvider>
    </AuthProvider>
  );
};

const AuthWrapper = () => {
  const { user, isLoading } = useAuth();

  if (isLoading) {
    return <LoadingFallback />;
  }

  if (!user) {
    return <Login />;
  }

  return <AppContent />;
};

export default App;
