import { useState, useMemo, useEffect, useRef } from 'react';
import { Card } from '@/components/ui/card';
import { Input } from '@/components/ui/input';
import { Textarea } from '@/components/ui/textarea';
import { Button } from '@/components/ui/button';
import { Badge } from '@/components/ui/badge';
import { Skeleton } from '@/components/ui/skeleton';
import { Select, SelectContent, SelectItem, SelectTrigger, SelectValue } from '@/components/ui/select';
import {
  ArrowLeft, Search, Filter, Download, MapPin, Phone, CheckCircle, Calendar, User, Building, FileText, Upload, Users, QrCode, ThumbsUp, Share2, Mic, UserPlus
} from 'lucide-react';
import { toast } from '@/hooks/use-toast';
import * as XLSX from 'xlsx';
import { supabase } from "@/integrations/supabase/client";
import { useLanguage } from '@/contexts/LanguageContext';
import { Html5QrcodeScanner } from 'html5-qrcode';
import { useDebounce } from '@/hooks/useDebounce';
import { VoiceInput } from '@/components/VoiceInput';

// Mock voter data
const mockVoters = [
  {
    id: 'V001',
    name: 'राजेश कुमार शर्मा',
    age: 45,
    gender: 'Male',
    mobile: '9876543210',
    address: 'Shop No. 15, Gandhi Nagar, Pune - 411001',
    boothNo: 'B101',
    cardNo: 'ABC1234567',
    caste: 'General',
    alive: true,
    profession: 'Business',
    education: 'Graduate'
  },
  {
    id: 'V002',
    name: 'सुनीता देवी पटेल',
    age: 38,
    gender: 'Female',
    mobile: '9876543211',
    address: 'Flat 205, Shivaji Housing Society, Mumbai - 400001',
    boothNo: 'B102',
    cardNo: 'ABC1234568',
    caste: 'OBC',
    alive: true,
    profession: 'Teacher',
    education: 'Post Graduate'
  },
  {
    id: 'V003',
    name: 'अमित राज वर्मा',
    age: 29,
    gender: 'Male',
    mobile: '9876543212',
    address: 'House No. 45, Model Town, Delhi - 110001',
    boothNo: 'B103',
    cardNo: 'ABC1234569',
    caste: 'General',
    alive: true,
    profession: 'Engineer',
    education: 'Engineering'
  },
  {
    id: 'V004',
    name: 'प्रिया सिंह',
    age: 25,
    gender: 'Female',
    mobile: '9876543213',
    address: 'Apartment 12B, Green City, Bangalore - 560001',
    boothNo: 'B104',
    cardNo: 'ABC1234570',
    caste: 'General',
    alive: true,
    profession: 'Software Developer',
    education: 'Engineering'
  },
  {
    id: 'V005',
    name: 'रामचंद्र यादव',
    age: 52,
    gender: 'Male',
    mobile: '9876543214',
    address: 'Village: Rampur, Tehsil: Sadar, Lucknow - 226001',
    boothNo: 'B105',
    cardNo: 'ABC1234571',
    caste: 'OBC',
    alive: true,
    profession: 'Farmer',
    education: 'High School'
  }
];

interface SearchViewProps {
  searchType: string;
  onBack: () => void;
  onVoterSelect?: (voter: any, multiSelect?: boolean) => void;
  voters?: any[] | null;
  onAddMember?: () => void;
  onFamilyChange?: (updatedVoters: any[]) => void;
  onDeleteMembers?: (voterIds: string[]) => void;
  onSpecialVoterAdd?: (voter: any) => void;
  onAssignPartyWorker?: (voter: any | any[]) => void;
}

const SearchView = ({ searchType, onBack, onVoterSelect, voters: propVoters, onAddMember, onFamilyChange, onDeleteMembers, onSpecialVoterAdd, onAssignPartyWorker }: SearchViewProps) => {
  const { t, language } = useLanguage();
  const [searchTerm, setSearchTerm] = useState('');
  const [selectedBooth, setSelectedBooth] = useState('all');
  const [selectedAge, setSelectedAge] = useState('all');
  const [showImportModal, setShowImportModal] = useState(false);
  const [isEditMode, setIsEditMode] = useState(false);
  // States for individual search fields
  const [lastName, setLastName] = useState('');
  const [firstName, setFirstName] = useState('');
  const [middleName, setMiddleName] = useState('');
  const [cardNo, setCardNo] = useState('');
  const [boothNo, setBoothNo] = useState('');
  const [srNo, setSrNo] = useState('');
  const [ageFrom, setAgeFrom] = useState('');
  const [ageTo, setAgeTo] = useState('');
  const [gender, setGender] = useState('Both');
  const [caste, setCaste] = useState('');
  const [society, setSociety] = useState('');
  const [nagar, setNagar] = useState('');
  const [favour, setFavour] = useState('');
  const [address, setAddress] = useState('');
  const [message, setMessage] = useState('');

  const [image, setImage] = useState<File | null>(null);

  const [favourInput, setFavourInput] = useState('');

  const [selectedVoterIds, setSelectedVoterIds] = useState<string[]>([]);
  const [showScanner, setShowScanner] = useState(false);

  // State to hold active search criteria, updated on button click
  const [activeSearch, setActiveSearch] = useState({
    term: '', lastName: '', firstName: '', middleName: '', cardNo: '', boothNo: '', srNo: '',
    ageFrom: '', ageTo: '', gender: 'Both', caste: '', society: '', nagar: '', favour: '', address: ''
  });

  // Create party options with translation keys
  const partyOptions = [
    { value: 'BJP', label: t('party.bjp') },
    { value: 'Congress', label: t('party.congress') },
    { value: 'Rashtravadi Congress (SP)', label: t('party.ncp_sp') },
    { value: 'Rashtravadi Congress (AP)', label: t('party.ncp_ap') },
    { value: 'Shiv Sena (Uddhav Thackeray)', label: t('party.shivSena_uddhav') },
    { value: 'Shiv Sena (Shinde)', label: t('party.shivSena_shinde') },
    { value: 'MNS (Maharashtra Navnirman Sena)', label: t('party.mns') },
    { value: 'Vanchit Aghadi', label: t('party.vanchit') },
    { value: 'Prahar', label: t('party.prahar') },
    { value: 'Shetkari Kamgar Paksha (Shekap)', label: t('party.shetkari') },
    { value: 'Communist Party', label: t('party.communist') },
    { value: 'AIMIM (All India Majlis-e-Ittehad-ul-Muslimeen)', label: t('party.aimim') },
    { value: 'Other', label: t('party.other') }
  ];
  const [fetchedVoters, setFetchedVoters] = useState<any[]>([]);
  const [loading, setLoading] = useState(false);
  const [loadingIds, setLoadingIds] = useState<Set<string>>(new Set());
  const [page, setPage] = useState(1);
  const [pageSize, setPageSize] = useState(50);
  const [totalCount, setTotalCount] = useState<number>(0);
  const [allAcNumbers, setAllAcNumbers] = useState<string[]>([]);
  const fileInputRef = useRef<HTMLInputElement>(null);
  const scrollContainerRef = useRef<HTMLDivElement>(null);

  const handleScroll = (e: React.UIEvent<HTMLDivElement>) => {
    // Infinite scroll removed in favor of pagination buttons
  };

  useEffect(() => {
    if (searchType === 'name') {
      setPageSize(50);
    }
  }, [searchType]);

  const getSearchTitle = (type: string) => {
    if (type === 'assign-party-worker') return t('search.assignVoterToPartyWorker');
    if (type === 'special-voter-selection') return t('search.addSpecialVoter');
    if (type === 'sendMessage') return t('search.sendMessageToVoters');
    if (type === 'favour') return t('search.assignParty');
    if (type === 'advanced-search') return t('search.advancedSearch');
    if (type === 'name-wise-selection') return t('search.selectVotersForSurvey');
    if (type === 'add-family-member') return t('search.addFamilyMember');
    if (type === 'familyslip') return t('search.familySlip');
    if (type === 'voting-pending') return t('search.votingPending');
    if (type === 'voting-complete') return t('search.votedVoters');
    if (type === 'family-voters') return t('search.familyMembers');
    if (type === 'booth-voters') return t('search.boothVoters');
    if (type === 'address-voters') return t('search.addressVoters');
    if (type === 'housenumber-voters') return t('search.houseNumberVoters');
    if (type === 'lastname-voters') return t('search.lastNameVoters');
    if (type === 'caste-voters') return t('search.casteVoters');
    if (type === 'favour-voters') return t('search.partyVoters');
    if (type === 'society-voters') return t('search.societyVoters');
    if (type === 'nagar-voters') return t('search.nagarVoters');
    if (type === 'education-voters') return t('search.educationVoters');
    if (type === 'profession-voters') return t('search.professionVoters');
    return t('search.searchResults');
  };

  // Debounce search/filters so typing triggers backend calls without spamming
  const debouncedTerm = useDebounce(searchTerm, 300);
  const filtersObj = useMemo(() => ({
    lastName, firstName, middleName, cardNo, boothNo, srNo, ageFrom, ageTo, gender, caste, society, nagar, favour, address
  }), [lastName, firstName, middleName, cardNo, boothNo, srNo, ageFrom, ageTo, gender, caste, society, nagar, favour, address]);

  const debouncedAdvanced = useDebounce(filtersObj, 300);

  // Keep activeSearch in sync as user types (server-side filtering)
  useEffect(() => {
    setActiveSearch({
      term: debouncedTerm,
      lastName: debouncedAdvanced.lastName,
      firstName: debouncedAdvanced.firstName,
      middleName: debouncedAdvanced.middleName,
      cardNo: debouncedAdvanced.cardNo,
      boothNo: debouncedAdvanced.boothNo,
      srNo: debouncedAdvanced.srNo,
      ageFrom: debouncedAdvanced.ageFrom,
      ageTo: debouncedAdvanced.ageTo,
      gender: debouncedAdvanced.gender,
      caste: debouncedAdvanced.caste,
      society: debouncedAdvanced.society,
      nagar: debouncedAdvanced.nagar,
      favour: debouncedAdvanced.favour,
      address: debouncedAdvanced.address,
    });
    setPage(1);
  }, [debouncedTerm, debouncedAdvanced]);

  // Build and run a paginated, filtered query against Supabase
  const fetchVotersPage = useMemo(() => {
    return async (pageNum: number, pageSizeNum: number) => {
      try {
        setLoading(true);

        const buildBaseQuery = () => {
          let query: any = supabase
            .from('voters')
            .select('*', { count: 'exact' });

          const filters = activeSearch;
          if (filters.term) {
            const st = filters.term.trim();
            if (st) {
              query = query.or(
                `applicant_full_name.ilike.%${st}%,applicant_full_name_l1.ilike.%${st}%,epic_number.ilike.%${st}%,v_address.ilike.%${st}%,part_no.ilike.%${st}%`
              );
            }
          }
          if (filters.lastName) {
            query = query.or(
              `applicant_full_name.ilike.${filters.lastName}%,applicant_full_name.ilike.% ${filters.lastName}%,applicant_full_name_l1.ilike.${filters.lastName}%,applicant_full_name_l1.ilike.% ${filters.lastName}%`
            );
          }
          if (filters.firstName) {
            query = query.or(`applicant_full_name.ilike.${filters.firstName} %,applicant_full_name.ilike.${filters.firstName},applicant_full_name_l1.ilike.${filters.firstName} %,applicant_full_name_l1.ilike.${filters.firstName}`);
          }
          if (filters.middleName) query = query.or(`applicant_full_name.ilike.%${filters.middleName}%,applicant_full_name_l1.ilike.%${filters.middleName}%`);
          if (filters.cardNo) query = query.ilike('epic_number', `%${filters.cardNo}%`);
          if (filters.boothNo) query = query.ilike('part_no', `%${filters.boothNo}%`);
          if (filters.srNo) {
            const srParts = filters.srNo.split(',').map((s) => s.trim()).filter(Boolean);
            if (srParts.length > 0) {
              query = query.in('slnoinpart', srParts);
            }
          }
          if (filters.caste) query = query.ilike('caste', `%${filters.caste}%`);
          if (filters.society) query = query.ilike('society', `%${filters.society}%`);
          if (filters.nagar) query = query.ilike('nagar', `%${filters.nagar}%`);
          if (filters.favour) query = query.ilike('favor_status', `%${filters.favour}%`);
          if (filters.address) query = query.ilike('v_address', `%${filters.address}%`);

          if (searchType === 'mobile') query = query.not('mobile_number', 'is', null).neq('mobile_number', '');
          if (searchType === 'dead') query = query.eq('is_dead', true);
          if (searchType === 'birthday') query = query.filter('birthday', 'not.is', null);
          if (searchType === 'visited') query = query.not('survey_status', 'is', null).neq('survey_status', '').neq('survey_status', 'pending');
          if (searchType === 'society') query = query.not('society', 'is', null).neq('society', '');
          if (searchType === 'nagar') query = query.not('nagar', 'is', null).neq('nagar', '');
          if (searchType === 'voting-pending') query = query.or('favor_status.is.null,favor_status.neq.voted');
          if (searchType === 'voting-complete') query = query.eq('favor_status', 'voted');

          if (filters.ageFrom) query = query.gte('age', Number(filters.ageFrom));
          if (filters.ageTo) query = query.lte('age', Number(filters.ageTo));
          if (filters.gender && filters.gender !== 'Both') query = query.eq('gender', filters.gender);

          if (selectedBooth !== 'all') query = query.eq('part_no', selectedBooth);

          if (searchType === 'name') {
            // Sort by slnoinpart as requested
            query = query.order('slnoinpart', { ascending: true });
          }

          return query;
        };

        if (searchType === 'duplicate' || searchType === 'alphabetical') {
          const allVoters: any[] = [];
          const pageSize = 2000;
          let page = 0;
          let hasMore = true;
          let totalCountFromQuery = 0;

          while (hasMore) {
            const query = buildBaseQuery();
            const { data, error, count } = await query.range(page * pageSize, (page + 1) * pageSize - 1);

            if (error) throw error;

            if (count) totalCountFromQuery = count;

            if (data && data.length > 0) {
              allVoters.push(...data);
              page++;
            } else {
              hasMore = false;
            }

            if (data && data.length < pageSize) {
              hasMore = false;
            }
          }

          setFetchedVoters(allVoters);
          console.log('Duplicate Search: Fetched total voters:', allVoters.length);
          setTotalCount(totalCountFromQuery || allVoters.length);
        } else {
          const query = buildBaseQuery();
          const from = (pageNum - 1) * pageSizeNum;
          const to = from + pageSizeNum - 1;
          const { data, error, count } = await query.range(from, to);
          if (error) throw error;

          setFetchedVoters(data || []);
          setTotalCount(count || 0);
        }
      } catch (err) {
        console.error('Error fetching voters (paginated):', err);
        toast({ title: 'Error', description: 'Failed to load voters from database', variant: 'destructive' });
        setFetchedVoters([]);
        setTotalCount(0);
      } finally {
        setLoading(false);
      }
    };
  }, [activeSearch, searchType, selectedBooth]);

  // Special handling for duplicate search - use database query
  useEffect(() => {
    if (searchType === 'duplicate' && !propVoters) {
      const fetchDuplicates = async () => {
        setLoading(true);
        try {
          console.log('Fetching duplicate voters using RPC...');
          // @ts-ignore
          // Fetch up to 10,000 duplicates (Supabase default is 1000)
          const { data, error } = await supabase.rpc('get_duplicate_voters').range(0, 10000);

          if (error) throw error;

          console.log('Duplicate Search: Fetched total voters:', ((data as any[]) || []).length);
          setFetchedVoters(data || []);
          setTotalCount(((data as any[]) || []).length);

          if (!data || (data as any[]).length === 0) {
            console.log('No duplicates found.');
          }
        } catch (err) {
          console.error('Error fetching duplicates:', err);
          toast({ title: 'Error', description: 'Failed to find duplicate voters', variant: 'destructive' });
          setFetchedVoters([]);
          setTotalCount(0);
        } finally {
          setLoading(false);
        }
      };

      fetchDuplicates();
      return; // Don't run the normal fetch
    }
  }, [searchType, propVoters]);



  // Fetch all unique AC numbers (part_no) from database - OPTIMIZED VERSION
  useEffect(() => {
    const fetchAllAcNumbers = async () => {
      try {
        // Check cache first
        const cacheKey = 'all-ac-numbers';
        const cached = sessionStorage.getItem(cacheKey);
        if (cached) {
          const { data: cachedData, timestamp } = JSON.parse(cached);
          const age = Date.now() - timestamp;
          // Cache for 30 minutes
          if (age < 1800000) {
            setAllAcNumbers(cachedData);
            return;
          }
        }

        // Use RPC function to get distinct part numbers efficiently
        const { data, error } = await supabase.rpc('get_distinct_part_numbers');

        if (error) {
          console.error('Error fetching AC numbers via RPC:', error);
          // Fallback: Try direct query with distinct
          const { data: fallbackData, error: fallbackError } = await supabase
            .from('voters')
            .select('part_no')
            .not('part_no', 'is', null)
            .neq('part_no', '')
            .limit(1000); // Limit to prevent excessive data

          if (fallbackError) throw fallbackError;

          // Extract unique values
          const uniqueAcNumbers = Array.from(new Set(
            (fallbackData || []).map((v: any) => v.part_no).filter(Boolean)
          )).sort((a: string, b: string) => {
            const numA = parseInt(a);
            const numB = parseInt(b);
            if (!isNaN(numA) && !isNaN(numB)) {
              return numA - numB;
            }
            return a.localeCompare(b);
          });

          setAllAcNumbers(uniqueAcNumbers as string[]);
          // Cache the result
          sessionStorage.setItem(cacheKey, JSON.stringify({
            data: uniqueAcNumbers,
            timestamp: Date.now()
          }));
          return;
        }

        // Process RPC results
        const uniqueAcNumbers = (data || [])
          .map((row: any) => row.part_no)
          .filter(Boolean)
          .sort((a: string, b: string) => {
            const numA = parseInt(a);
            const numB = parseInt(b);
            if (!isNaN(numA) && !isNaN(numB)) {
              return numA - numB;
            }
            return a.localeCompare(b);
          });

        setAllAcNumbers(uniqueAcNumbers as string[]);

        // Cache the result
        sessionStorage.setItem(cacheKey, JSON.stringify({
          data: uniqueAcNumbers,
          timestamp: Date.now()
        }));
      } catch (err) {
        console.error('Error fetching AC numbers:', err);
      }
    };

    fetchAllAcNumbers();
  }, []);

  // Trigger initial and subsequent paginated loads unless propVoters provided
  useEffect(() => {
    // Skip normal fetch for duplicate search - it has its own fetch logic
    if (searchType === 'duplicate') {
      return;
    }

    if (propVoters) {
      setFetchedVoters(propVoters);
      setTotalCount(propVoters.length);
    } else {
      fetchVotersPage(page, pageSize);
    }
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [page, pageSize, fetchVotersPage, propVoters, searchType]);

  const displayVoters = useMemo(() => {
    return (fetchedVoters || []).map((row: any) => {
      // Use language-specific fields based on current language
      const isMarathi = language === 'mr';

      return {
        id: row.id,
        name: isMarathi
          ? (row.applicant_full_name || row.applicant_full_name_l1 || 'Unknown')
          : (row.applicant_full_name_l1 || row.applicant_full_name || 'Unknown'),
        firstName: isMarathi ? (row.applicant_full_name || '').split(' ')[0] : (row.applicant_full_name_l1 || '').split(' ')[0],
        lastName: isMarathi ? (row.applicant_full_name || '').split(' ').pop() : (row.applicant_full_name_l1 || '').split(' ').pop(),
        srNo: (row.slnoinpart || '').toString(),
        age: row.age ?? undefined,
        gender: isMarathi
          ? (row.gender === 'F' ? 'स्त्री' : row.gender === 'M' ? 'पु' : row.gender)
          : (row.gender === 'F' ? 'Female' : row.gender === 'M' ? 'Male' : row.gender),
        mobile: row.mobile_number || '',
        address: isMarathi
          ? (row.v_address || row.booth_address || row.v_address_l1 || row.booth_address_l1 || '')
          : (row.v_address_l1 || row.booth_address_l1 || row.v_address || row.booth_address || ''),
        boothNo: (row.part_no || '').toString(),
        cardNo: row.epic_number || '',
        caste: row.caste || '',
        profession: row.profession || '',
        education: row.education || '',
        is_dead: !!row.is_dead,
        birthday: row.birthday || '',
        is_visited: !!row.is_visited,
        society: row.society || '',
        nagar: row.nagar || '',
        favor_status: row.favor_status || '',
        survey_status: row.survey_status || '',
        house_number: row.house_number || '',
        // Hidden fields for search
        nameEn: row.applicant_full_name_l1 || '',
        nameMr: row.applicant_full_name || '',
        firstNameEn: (row.applicant_full_name_l1 || '').trim().split(' ')[0],
        lastNameEn: (row.applicant_full_name_l1 || '').trim().split(' ').pop(),
        firstNameMr: (row.applicant_full_name || '').trim().split(' ')[0],
        lastNameMr: (row.applicant_full_name || '').trim().split(' ').pop(),
        addressEn: row.v_address_l1 || '',
        addressMr: row.v_address || '',
      };
    });
  }, [fetchedVoters, language]);

  const filteredVoters = useMemo(() => {
    // For duplicate search, the data is already filtered by the database query
    // Just return the display voters as-is
    if (searchType === 'duplicate') {
      return displayVoters;
    }


    let filtered = displayVoters;
    let baseVoters = displayVoters;
    let applyAdvancedSearch = false;

    if (searchType === 'mobile') {
      baseVoters = displayVoters.filter(voter => voter.mobile && voter.mobile.trim() !== '');
    }
    if (searchType === 'dead') {
      baseVoters = displayVoters.filter(voter => voter.is_dead);
      applyAdvancedSearch = true;
    }
    if (searchType === 'birthday') {
      baseVoters = displayVoters.filter(voter => voter.birthday && voter.birthday.trim() !== '');
      applyAdvancedSearch = true;
    }
    if (searchType === 'visited') {
      baseVoters = displayVoters.filter(voter => voter.survey_status && voter.survey_status.trim() !== '' && voter.survey_status !== 'pending');
    }
    if (searchType === 'society') {
      baseVoters = displayVoters.filter(voter => voter.society && voter.society.trim() !== '');
    }
    if (searchType === 'nagar') {
      baseVoters = displayVoters.filter(voter => voter.nagar && voter.nagar.trim() !== '');
    }
    if (searchType === 'voting-pending') {
      baseVoters = displayVoters.filter(voter => !voter.favor_status || voter.favor_status !== 'voted');
      applyAdvancedSearch = true;
    }
    if (searchType === 'voting-complete') {
      baseVoters = displayVoters.filter(voter => voter.favor_status === 'voted');
      applyAdvancedSearch = true;
    }
    filtered = baseVoters;

    const { term, lastName, firstName, middleName, cardNo, boothNo, srNo, ageFrom, ageTo, gender, caste, society, nagar, favour, address } = activeSearch;

    if (applyAdvancedSearch || ['name', 'alphabetical', 'booth-voters', 'address-voters', 'familyslip', 'favour', 'favour-voters', 'castallocation-voters', 'caste-voters', 'caste', 'society-voters', 'nagar-voters', 'education-voters', 'profession-voters', 'advanced-search', 'sendMessage', 'assign-party-worker', 'special-voter-selection', 'voting-pending', 'add-family-member'].includes(searchType)) {
      if (term) {
        const st = term.toLowerCase();
        filtered = filtered.filter(voter =>
          (voter.name || '').toLowerCase().includes(st) ||
          (voter.nameEn || '').toLowerCase().includes(st) ||
          (voter.nameMr || '').toLowerCase().includes(st) ||
          (voter.cardNo || '').toLowerCase().includes(st) ||
          (voter.address || '').toLowerCase().includes(st) ||
          (voter.addressEn || '').toLowerCase().includes(st) ||
          (voter.addressMr || '').toLowerCase().includes(st) ||
          (voter.boothNo || '').toLowerCase().includes(st) ||
          (voter.mobile || '').includes(term)
        );
      }
      if (lastName) {
        const ln = lastName.toLowerCase();
        filtered = filtered.filter(voter =>
          (voter.lastName || '').toLowerCase().startsWith(ln) ||
          (voter.lastNameEn || '').toLowerCase().startsWith(ln) ||
          (voter.lastNameMr || '').toLowerCase().startsWith(ln)
        );
      }
      if (firstName) {
        const fn = firstName.toLowerCase();
        filtered = filtered.filter(voter =>
          (voter.firstName || '').toLowerCase() === fn ||
          (voter.firstNameEn || '').toLowerCase() === fn ||
          (voter.firstNameMr || '').toLowerCase() === fn
        );
      }
      if (middleName) {
        // Middle name is not a separate field, so we search within the full name
        const mn = middleName.toLowerCase();
        filtered = filtered.filter(voter =>
          (voter.name || '').toLowerCase().includes(mn) ||
          (voter.nameEn || '').toLowerCase().includes(mn) ||
          (voter.nameMr || '').toLowerCase().includes(mn)
        );
      }
      if (cardNo) {
        filtered = filtered.filter(voter => (voter.cardNo || '').toLowerCase().includes(cardNo.toLowerCase()));
      }
      if (boothNo) {
        filtered = filtered.filter(voter => (voter.boothNo || '').toLowerCase().includes(boothNo.toLowerCase()));
      }
      if (srNo) {
        const searchSrNos = srNo.split(',').map(s => s.trim()).filter(Boolean);
        if (searchSrNos.length > 0) {
          const srNoSet = new Set(searchSrNos);
          filtered = filtered.filter(voter => srNoSet.has(voter.srNo || ''));
        }
      }
      if (caste) {
        const c = caste.toLowerCase();
        filtered = filtered.filter(voter => (voter.caste || '').toLowerCase().includes(c));
      }
      if (society) {
        const s = society.toLowerCase();
        filtered = filtered.filter(voter => (voter.society || '').toLowerCase().includes(s));
      }
      if (nagar) {
        const n = nagar.toLowerCase();
        filtered = filtered.filter(voter => (voter.nagar || '').toLowerCase().includes(n));
      }
      if (favour) {
        const f = favour.toLowerCase();
        filtered = filtered.filter(voter => (voter.favor_status || '').toLowerCase().includes(f));
      }
      if (address) {
        const a = address.toLowerCase();
        filtered = filtered.filter(voter => (voter.address || '').toLowerCase().includes(a));
      }
    } else if (term) {
      const st = term.toLowerCase();
      filtered = filtered.filter(voter =>
        (voter.name || '').toLowerCase().includes(st) ||
        (voter.nameEn || '').toLowerCase().includes(st) ||
        (voter.nameMr || '').toLowerCase().includes(st) ||
        (voter.mobile || '').includes(term) ||
        (voter.cardNo || '').toLowerCase().includes(st) ||
        (voter.address || '').toLowerCase().includes(st) ||
        (voter.addressEn || '').toLowerCase().includes(st) ||
        (voter.addressMr || '').toLowerCase().includes(st) ||
        (voter.boothNo || '').toLowerCase().includes(st)
      );
    }

    if (searchType === 'age' || searchType === 'advanced-search') {
      const from = parseInt(ageFrom, 10);
      const to = parseInt(ageTo, 10);

      if (!isNaN(from)) {
        filtered = filtered.filter(voter => (voter.age ?? 0) >= from);
      }
      if (!isNaN(to)) {
        filtered = filtered.filter(voter => (voter.age ?? 0) <= to);
      }
      if (gender !== 'Both') {
        filtered = filtered.filter(voter => voter.gender === gender);
      }
    }

    if (selectedBooth !== 'all') {
      filtered = filtered.filter(voter => (voter.boothNo || '') === selectedBooth);
    }

    if (selectedAge !== 'all') {
      const [min, max] = selectedAge.split('-').map(Number);
      filtered = filtered.filter(voter => (voter.age ?? 0) >= min && (voter.age ?? 0) <= max);
    }

    // For alphabetical and name search types, group by first letter and show complete groups
    // This ensures all A candidates are shown before any B candidates, etc.
    if (searchType === 'alphabetical') {
      // Group voters by first letter of their name
      const groupedVoters = [...filtered].reduce((groups: { [key: string]: any[] }, voter) => {
        const firstLetter = (voter.name || '').charAt(0).toUpperCase();
        const letter = firstLetter.match(/[A-Z]/) ? firstLetter : '#';

        if (!groups[letter]) {
          groups[letter] = [];
        }
        groups[letter].push(voter);
        return groups;
      }, {});

      // Sort each group alphabetically and return as flat array
      // This ensures all candidates in each letter group are shown together
      const finalResult: any[] = [];
      Object.keys(groupedVoters)
        .sort((a, b) => {
          if (a === '#') return 1; // Numbers/special chars go to end
          if (b === '#') return -1;
          return a.localeCompare(b);
        })
        .forEach(letter => {
          // Sort voters within each letter group alphabetically
          groupedVoters[letter]
            .sort((a, b) => (a.name || '').localeCompare(b.name || ''))
            .forEach(voter => finalResult.push(voter));
        });

      return finalResult;
    }

    return [...filtered].sort((a, b) => {
      const numA = parseInt(a.srNo || '0', 10);
      const numB = parseInt(b.srNo || '0', 10);
      return numA - numB;
    });
  }, [activeSearch, selectedBooth, selectedAge, searchType, displayVoters]);

  // Debounced count for voting-pending button to prevent blinking
  const debouncedVoterCount = useDebounce(
    searchType === 'voting-pending' ? filteredVoters.length : 0,
    300
  );



  const handleSearch = () => {
    // Kept for manual trigger; typing already triggers via debounce
    setActiveSearch({
      term: searchTerm,
      lastName,
      firstName,
      middleName,
      cardNo,
      boothNo,
      srNo,
      ageFrom,
      ageTo,
      gender,
      caste, society, nagar, favour, address
    });
    setPage(1);
  };

  const handleReset = () => {
    setSearchTerm('');
    setLastName('');
    setFirstName('');
    setMiddleName('');
    setCardNo('');
    setBoothNo('');
    setSrNo('');
    setAgeFrom('');
    setAgeTo('');
    setCaste('');
    setSociety('');
    setNagar('');
    setFavour('');
    setAddress('');
    setGender('Both');
    setActiveSearch({
      term: '', lastName: '', firstName: '', middleName: '', cardNo: '', boothNo: '', srNo: '',
      ageFrom: '', ageTo: '', gender: 'Both', caste: '', society: '', nagar: '', favour: '', address: ''
    });
    setPage(1);
  };

  const handleVoterSelectionToggle = (voterId: string) => {
    setSelectedVoterIds(prev =>
      prev.includes(voterId)
        ? prev.filter(id => id !== voterId)
        : [...prev, voterId]
    );
  };

  const handleSelectAll = () => {
    const allFilteredIds = filteredVoters.map(v => v.id);
    setSelectedVoterIds(allFilteredIds);
  };

  const handleVotingDone = async () => {
    const idsToUpdate = searchType === 'voting-pending' ? filteredVoters.map(v => v.id) : selectedVoterIds;

    if (idsToUpdate.length === 0) {
      toast({ title: 'No voters found', description: 'No voters to mark as voted.', variant: 'destructive' });
      return;
    }

    setLoading(true);
    try {
      const { error } = await supabase
        .from('voters')
        .update({ favor_status: 'voted' })
        .in('id', idsToUpdate);

      if (error) throw error;

      toast({ title: 'Success', description: `${idsToUpdate.length} voters marked as voted.` });

      // Refresh the data by refetching from database
      if (searchType === 'voting-pending') {
        // For voting-pending, refetch the data to show updated status
        const { data: refreshedData, error: refreshError } = await supabase
          .from('voters')
          .select('*')
          .or('favor_status.is.null,favor_status.neq.voted');

        if (!refreshError && refreshedData) {
          setFetchedVoters(refreshedData);
          setTotalCount(refreshedData.length);
        }
      } else {
        // For other search types, remove the updated voters
        setFetchedVoters(prev => prev.filter(v => !idsToUpdate.includes(v.id)));
      }
      setSelectedVoterIds([]);

    } catch (error: any) {
      console.error('Error marking voters as voted:', error);
      toast({
        title: 'Update Failed',
        description: error.message || 'Could not update voting status.',
        variant: 'destructive'
      });
    } finally {
      setLoading(false);
    }
  };

  const handleSaveFavour = async () => {
    if (selectedVoterIds.length === 0 || !favourInput) {
      toast({
        title: 'Cannot Save',
        description: 'Please select at least one voter and enter a favour status.',
        variant: 'destructive',
      });
      return;
    }

    setLoading(true);
    try {
      const { error } = await supabase
        .from('voters')
        .update({ favor_status: favourInput })
        .in('id', selectedVoterIds);

      if (error) {
        throw error;
      }

      toast({
        title: 'Success',
        description: `Updated favour status for ${selectedVoterIds.length} voters.`,
      });

      setSelectedVoterIds([]);
      setFavourInput('');
    } catch (error: any) {
      console.error('Error saving favour status:', error);
      toast({ title: 'Error', description: error.message || 'Failed to save favour status.', variant: 'destructive' });
    } finally {
      setLoading(false);
    }
  };

  const handleDeleteVoters = (voterIds: string[]) => {
    if (onDeleteMembers) {
      onDeleteMembers(voterIds);
      setSelectedVoterIds([]);
      return;
    }

    const updatedVoters = fetchedVoters.filter(voter => !voterIds.includes(voter.id));
    if (onFamilyChange) {
      onFamilyChange(updatedVoters);
    }
    setSelectedVoterIds([]);
    toast({
      title: 'Members Deleted',
      description: `${voterIds.length} member(s) have been removed from the family.`,
    });
  };

  const handlePrintFamilySlip = () => {
    const selectedVoters = fetchedVoters.filter(v => selectedVoterIds.includes(v.id));
    if (selectedVoters.length === 0) return;

    const printContent = selectedVoters.map(voter => {
      const voterName = voter.applicant_full_name || voter.applicant_full_name_l1 || 'Unknown';
      return `
      <div style="font-family: Arial, sans-serif; padding: 15px; border: 1px solid #ccc; margin-bottom: 15px; page-break-inside: avoid;">
        <h3 style="text-align: center; margin: 0; font-size: 16px;">विधानसभा मतदारसंघ निवडणूक - 2025</h3>
        <hr>
        <p style="margin: 4px 0; font-size: 14px;"><b>बूथ नं :</b> ${voter?.ac_no || ''}-${voter?.part_no || ''}</p>
        <p style="margin: 4px 0; font-size: 14px;"><b>अनु क्र. :</b> ${voter?.slnoinpart || ''}</p>
        <p style="margin: 4px 0; font-size: 14px;"><b>नाव :</b> ${voterName}</p>
        <p style="margin: 4px 0; font-size: 14px;"><b>कार्ड नं :</b> ${voter?.epic_number || ''}</p>
        <p style="margin: 4px 0; font-size: 14px;"><b>मतदान केंद्र :</b> ${voter?.booth_address || voter?.booth_address_l1 || ''}</p>
      </div>
    `;
    }).join('');

    const printWindow = window.open('', '_blank');
    if (printWindow) {
      printWindow.document.write(`
      <html><head><title>Family Slip</title></head><body>${printContent}</body></html>
    `);
      printWindow.document.close();
      printWindow.focus();
      printWindow.print();
      printWindow.close();
    } else {
      toast({ title: 'Error', description: 'Could not open print window. Please disable pop-up blockers.', variant: 'destructive' });
    }
  };

  const handleShareFamilySlip = () => {
    const selectedVoters = fetchedVoters.filter(v => selectedVoterIds.includes(v.id));
    if (selectedVoters.length === 0) return;

    const message = selectedVoters.map(voter => {
      const voterName = voter.applicant_full_name || voter.applicant_full_name_l1 || 'Unknown';
      return `विधानसभा मतदारसंघ निवडणूक - 2025
------------------------------------
*बूथ नं* : ${voter?.ac_no || ''}-${voter?.part_no || ''}
*अनु क्र.* : ${voter?.slnoinpart || ''}
*नाव* : ${voterName}
*कार्ड नं* : ${voter?.epic_number || ''}
*मतदान केंद्र* : ${voter?.booth_address || voter?.booth_address_l1 || ''}`;
    }).join('\n\n');

    const encodedMessage = encodeURIComponent(message);
    const whatsappUrl = `https://wa.me/?text=${encodedMessage}`;

    window.open(whatsappUrl, '_blank');

    toast({ title: 'Opening WhatsApp', description: 'Family slip details are ready to be sent.' });
  };

  const handleShareMessage = async () => {
    if (selectedVoterIds.length === 0) {
      toast({ title: 'No voters selected', description: 'Please select at least one voter.', variant: 'destructive' });
      return;
    }
    if (!message) {
      toast({ title: 'No message', description: 'Please write a message to send.', variant: 'destructive' });
      return;
    }

    let imageUrl = '';
    if (image) {
      // This creates a temporary local URL for the image.
      // For a real app, you'd upload to a service like Supabase Storage first.
      imageUrl = URL.createObjectURL(image);
    }

    const fullMessage = `${message}${imageUrl ? `\n\n${imageUrl}` : ''}`;
    const encodedMessage = encodeURIComponent(fullMessage);

    const selectedVotersData = fetchedVoters.filter(v => selectedVoterIds.includes(v.id));

    // Note: WhatsApp URL scheme doesn't support sending to multiple numbers at once.
    // This will open a new tab for each selected voter.
    // For a better UX with bulk sending, WhatsApp Business API is required.
    selectedVotersData.forEach(voter => {
      if (voter.mobile_number) {
        const whatsappUrl = `https://wa.me/${voter.mobile_number.replace(/\D/g, '')}?text=${encodedMessage}`;
        window.open(whatsappUrl, '_blank');
      }
    });

    toast({ title: 'Opening WhatsApp', description: `Preparing message for ${selectedVoterIds.length} voters.` });
  };

  const handleExport = () => {
    toast({
      title: "Export Started",
      description: `Exporting ${filteredVoters.length} records to Excel...`,
    });
  };

  const handleImportClick = () => {
    fileInputRef.current?.click();
  };

  const handleFileChange = async (e: any) => {
    try {
      const file = e.target.files?.[0];
      if (!file) return;
      setLoading(true);
      toast({ title: "Importing...", description: "Parsing Excel file, please wait..." });

      const buffer = await file.arrayBuffer();
      const workbook = XLSX.read(buffer, { type: 'array' });
      const sheetName = workbook.SheetNames[0];
      const sheet = workbook.Sheets[sheetName];
      const rows: any[] = XLSX.utils.sheet_to_json(sheet, { defval: null });

      if (!rows.length) {
        toast({ title: 'No data found', description: 'The uploaded Excel file is empty.', variant: 'destructive' });
        return;
      }

      const mapped = rows.map((r) => ({
        ac_no: r['AC_NO']?.toString() ?? null,
        part_no: r['PART_NO']?.toString() ?? null,
        slnoinpart: r['SLNOINPART']?.toString() ?? null,
        section_no: r['SECTION_NO']?.toString() ?? null,
        house_number: r['HOUSE_NUMBER']?.toString() ?? null,
        applicant_full_name_l1: r['APPLICANT_FULL_NAME_L1'] ?? null,
        applicant_full_name: r['APPLICANT_FULL_NAME'] ?? null,
        applicant_first_name_l1: r['APPLICANT_FIRST_NAME_L1'] ?? null,
        applicant_first_name: r['APPLICANT_FIRST_NAME'] ?? null,
        applicant_last_name_l1: r['APPLICANT_LAST_NAME_L1'] ?? null,
        applicant_last_name: r['APPLICANT_LAST_NAME'] ?? null,
        age: r['AGE'] != null ? Number(r['AGE']) : null,
        gender: r['GENDER'] ?? null,
        relation_type: r['RELATION_TYPE'] ?? null,
        relation_full_name_l1: r['RELATION_FULL_NAME_L1'] ?? null,
        relation_full_name: r['RELATION_FULL_NAME'] ?? null,
        relation_last_name_l1: r['RELATION_LAST_NAME_L1'] ?? null,
        epic_number: r['EPIC_NUMBER'] ?? null,
        v_address_l1: r['V_ADDRESS_L1'] ?? null,
        v_address: r['V_ADDRESS'] ?? null,
        booth_address_l1: r['BOOTH_ADDRESS_L1'] ?? null,
        booth_address: r['BOOTH_ADDRESS'] ?? null,
      }));

      // Insert in chunks
      const chunkSize = 500;
      let inserted = 0;
      for (let i = 0; i < mapped.length; i += chunkSize) {
        const chunk = mapped.slice(i, i + chunkSize);
        const { error } = await (supabase as any).from('voters').insert(chunk);
        if (error) {
          console.error('Import error:', error);
          toast({ title: 'Import failed', description: error.message, variant: 'destructive' });
          break;
        }
        inserted += chunk.length;
      }

      // Refresh data
      const { data } = await (supabase as any).from('voters').select('*');
      setFetchedVoters(data || []);

      toast({ title: 'Import complete', description: `Inserted ${inserted} records.` });
    } catch (err: any) {
      console.error('File import error:', err);
      toast({ title: 'Error', description: err?.message || 'Failed to import file', variant: 'destructive' });
    } finally {
      setLoading(false);
      if (e?.target) e.target.value = '';
    }
  };

  if (searchType === 'import') {
    return (
      <div className="min-h-screen bg-background">
        <div className="bg-primary text-primary-foreground p-4">
          <div className="flex items-center gap-3">
            <Button
              variant="ghost"
              size="sm"
              onClick={onBack}
              className="text-primary-foreground hover:bg-white/10"
            >
              <ArrowLeft className="w-4 h-4" />
            </Button>
            <h1 className="text-lg font-semibold">Import Excel Data</h1>
          </div>
        </div>

        <div className="p-4">
          <Card className="card-elevated p-6 border-border">
            <div className="text-center space-y-4">
              <Upload className="w-16 h-16 text-primary mx-auto" />
              <h2 className="text-xl font-semibold">Upload Voter Data</h2>
              <p className="text-muted-foreground">
                Select an Excel file (.xlsx) containing voter information
              </p>
              <input
                type="file"
                accept=".xlsx,.xls"
                ref={fileInputRef}
                onChange={handleFileChange}
                className="hidden"
              />
              <Button className="btn-dashboard" onClick={handleImportClick}>
                <Upload className="w-4 h-4 mr-2" />
                Choose Excel File
              </Button>
              <div className="mt-6 text-left">
                <h3 className="font-semibold mb-2">Expected Excel Columns (exact headers):</h3>
                <div className="text-sm text-muted-foreground grid grid-cols-1 sm:grid-cols-2 gap-1">
                  <p>1. AC_NO</p>
                  <p>2. PART_NO</p>
                  <p>3. SLNOINPART</p>
                  <p>4. SECTION_NO</p>
                  <p>5. HOUSE_NUMBER</p>
                  <p>6. APPLICANT_FULL_NAME_L1</p>
                  <p>7. APPLICANT_FULL_NAME</p>
                  <p>8. APPLICANT_FIRST_NAME_L1</p>
                  <p>9. APPLICANT_FIRST_NAME</p>
                  <p>10. APPLICANT_LAST_NAME_L1</p>
                  <p>11. APPLICANT_LAST_NAME</p>
                  <p>12. AGE</p>
                  <p>13. GENDER</p>
                  <p>14. RELATION_TYPE</p>
                  <p>15. RELATION_FULL_NAME_L1</p>
                  <p>16. RELATION_FULL_NAME</p>
                  <p>17. RELATION_LAST_NAME_L1</p>
                  <p>18. EPIC_NUMBER</p>
                  <p>19. V_ADDRESS_L1</p>
                  <p>20. V_ADDRESS</p>
                  <p>21. BOOTH_ADDRESS_L1</p>
                  <p>22. BOOTH_ADDRESS</p>
                </div>
              </div>
            </div>
          </Card>
        </div>
      </div>
    );
  }

  if (searchType === 'about') {
    return (
      <div className="min-h-screen bg-background">
        <div className="bg-primary text-primary-foreground p-4">
          <div className="flex items-center gap-3">
            <Button
              variant="ghost"
              size="sm"
              onClick={onBack}
              className="text-primary-foreground hover:bg-white/10"
            >
              <ArrowLeft className="w-4 h-4" />
            </Button>
            <h1 className="text-lg font-semibold">About System</h1>
          </div>
        </div>

        <div className="p-4">
          <Card className="card-elevated p-6 border-border">
            <h2 className="text-xl font-semibold mb-4">Voter Management System</h2>
            <div className="space-y-4 text-muted-foreground">
              <p>A comprehensive electoral data management application designed for efficient voter information handling.</p>

              <div>
                <h3 className="font-semibold text-foreground mb-2">Features:</h3>
                <ul className="list-disc list-inside space-y-1 text-sm">
                  <li>Secure authentication with activation keys</li>
                  <li>Excel data import and export</li>
                  <li>Advanced search and filtering</li>
                  <li>Multiple categorization options</li>
                  <li>Mobile-responsive design</li>
                  <li>Offline data storage</li>
                </ul>
              </div>

              <div className="pt-4 border-t border-border">
                <p className="text-sm">Version 1.0 • Built with React & TypeScript</p>
              </div>
            </div>
          </Card>
        </div>
      </div>
    );
  }

  return (
    <div className="min-h-screen bg-background flex flex-col">
      {/* Header - Sticky */}
      <div className={`bg-primary text-primary-foreground p-4 ${searchType === 'advanced-search' ? '' : 'sticky top-0 z-50 shadow-lg max-h-screen overflow-y-auto'}`}>
        <div className="flex items-center gap-3 mb-4">
          <Button
            variant="ghost"
            size="sm"
            onClick={onBack}
            className="text-primary-foreground hover:bg-white/10"
          >
            <ArrowLeft className="w-4 h-4" />
          </Button>
          <h1 className="text-lg font-semibold">{getSearchTitle(searchType)}</h1>
        </div>

        {searchType === 'familyslip' && (
          <div className="flex gap-2 mb-4">
            <Button
              onClick={handlePrintFamilySlip}
              disabled={selectedVoterIds.length === 0}
              className="flex-1 bg-white text-white hover:bg-gray-200"
            >
              {t('action.printSelected')} ({selectedVoterIds.length})
            </Button>
            <Button
              onClick={handleShareFamilySlip}
              disabled={selectedVoterIds.length === 0}
              className="flex-1 bg-green-600 text-white hover:bg-green-700"
            >
              {t('action.shareSelected')} ({selectedVoterIds.length})
            </Button>
          </div>
        )}

        {searchType === 'sendMessage' && (
          <div className="space-y-2 mb-4">
            <Textarea
              placeholder={t('placeholder.writeMessage')}
              value={message}
              onChange={e => setMessage(e.target.value)}
              className="bg-white/10 border-white/20 text-primary-foreground placeholder:text-primary-foreground/60"
            />
            <Input type="file" accept="image/*" onChange={(e) => setImage(e.target.files?.[0] || null)} className="bg-white/10 border-white/20 text-primary-foreground file:text-primary-foreground" />
            <Button onClick={handleShareMessage} disabled={selectedVoterIds.length === 0 || !message} className="w-full bg-green-600 hover:bg-green-700">
              <Share2 className="w-4 h-4 mr-2" />
              Share on WhatsApp ({selectedVoterIds.length})
            </Button>
          </div>
        )}

        {searchType === 'favour' && (
          <div className="flex gap-2 mb-4">
            <Select value={favourInput} onValueChange={setFavourInput}>
              <SelectTrigger className="flex-1 bg-white/10 border-white/20 text-primary-foreground placeholder:text-primary-foreground/60">
                <SelectValue placeholder={t('placeholder.selectFavourStatus')} />
              </SelectTrigger>
              <SelectContent>
                {partyOptions.map(option => (
                  <SelectItem key={option.value} value={option.value}>
                    {option.label}
                  </SelectItem>
                ))}
              </SelectContent>
            </Select>
            <Button
              onClick={handleSaveFavour}
              disabled={selectedVoterIds.length === 0 || !favourInput}
            >
              {t('searchParty.saveParty')} ({selectedVoterIds.length})
            </Button>
          </div>
        )}

        {searchType === 'add-family-member' && (
          <div className="flex gap-2 mb-4">
            <Button
              onClick={() => {
                if (onVoterSelect && selectedVoterIds.length > 0) {
                  const selectedVotersData = fetchedVoters.filter(v => selectedVoterIds.includes(v.id));
                  if (selectedVotersData.length > 0) onVoterSelect(selectedVotersData, true);
                }
              }}
              disabled={selectedVoterIds.length === 0}
              className="w-full"
            >
              Add Selected Members ({selectedVoterIds.length})
            </Button>
          </div>
        )}

        {searchType === 'name-wise-selection' && (
          <div className="flex gap-2 mb-4">
            <Button
              onClick={() => {
                if (onVoterSelect && selectedVoterIds.length > 0) {
                  const selectedVotersData = fetchedVoters.filter(v => selectedVoterIds.includes(v.id));
                  if (selectedVotersData.length > 0) onVoterSelect(selectedVotersData, true);
                }
              }}
              disabled={selectedVoterIds.length === 0}
              className="w-full"
            >
              Start Survey for Selected ({selectedVoterIds.length})
            </Button>
          </div>
        )}

        {searchType === 'voting-pending' && (
          <div className="flex gap-2 mb-4">
            <Button
              onClick={handleVotingDone}
              disabled={filteredVoters.length === 0 || loading}
              className="w-full bg-green-600 hover:bg-green-700 transition-none focus:outline-none focus:ring-0"
            >
              {t('search.markAsVoted')} ({filteredVoters.length})
            </Button>
          </div>
        )}

        {searchType === 'assign-party-worker' && (
          <div className="flex gap-2 mb-4">
            <Button
              onClick={() => {
                if (onAssignPartyWorker && selectedVoterIds.length > 0) {
                  const selectedVotersData = fetchedVoters.filter(v => selectedVoterIds.includes(v.id));
                  if (selectedVotersData.length > 0) onAssignPartyWorker(selectedVotersData);
                }
              }}
              disabled={selectedVoterIds.length === 0}
              className="w-full"
            >
              {t('action.assign')} ({selectedVoterIds.length})
            </Button>
          </div>
        )}

        {/* Search Controls */}
        <div className="space-y-3">
          {/* Main Search Bar */}
          {(['name', 'alphabetical', 'booth-voters', 'address-voters', 'familyslip', 'voting-complete', 'education-voters', 'profession-voters', 'advanced-search', 'sendMessage', 'duplicate', 'mobile', 'housenumber-voters', 'lastname-voters', 'caste-voters', 'favourwise', 'favour-voters', 'nagar-voters', 'society-voters', 'dead', 'birthday', 'role', 'non-voters', 'survey', 'survey-completed', 'prabhag', 'add-family-member', 'assign-party-worker'].includes(searchType)) && (
            <div className="space-y-2">
              <div className="flex-1 relative">
                <Search className="absolute left-3 top-1/2 -translate-y-1/2 h-5 w-5 text-primary-foreground/60 z-10" />
                <VoiceInput
                  placeholder={t('placeholder.search')}
                  value={searchTerm}
                  onChange={(e) => setSearchTerm(e.target.value)}
                  className="pl-10 h-12 text-lg bg-white/10 border-white/20 text-primary-foreground placeholder:text-primary-foreground/60 focus:ring-2 focus:ring-white/30 transition-all"
                />
              </div>
            </div>
          )}

          {/* Age-wise Specific Search Bar - Moved to Top */}
          {(searchType === 'age' || searchType === 'advanced-search') && (
            <div className="space-y-2">
              <div className="flex-1 relative">
                <Search className="absolute left-3 top-1/2 -translate-y-1/2 h-5 w-5 text-primary-foreground/60 z-10" />
                <VoiceInput
                  placeholder={t('placeholder.lastNameFirstName')}
                  value={searchTerm}
                  onChange={(e) => setSearchTerm(e.target.value)}
                  className="pl-10 h-12 text-lg bg-white/10 border-white/20 text-primary-foreground placeholder:text-primary-foreground/60 focus:ring-2 focus:ring-white/30 transition-all"
                />
              </div>
            </div>
          )}
          {searchType !== 'voting-pending' && (
            <>
              <div className="grid grid-cols-3 gap-2">
                <div className="relative">
                  <VoiceInput placeholder={t('placeholder.lastName')} value={lastName} onChange={(e) => setLastName(e.target.value)} className="pr-10 bg-white/10 border-white/20 text-primary-foreground placeholder:text-primary-foreground/60" />
                </div>
                <div className="relative">
                  <VoiceInput placeholder={t('placeholder.firstName')} value={firstName} onChange={(e) => setFirstName(e.target.value)} className="pr-10 bg-white/10 border-white/20 text-primary-foreground placeholder:text-primary-foreground/60" />
                </div>
                <div className="relative">
                  <VoiceInput placeholder={t('placeholder.middleName')} value={middleName} onChange={(e) => setMiddleName(e.target.value)} className="pr-10 bg-white/10 border-white/20 text-primary-foreground placeholder:text-primary-foreground/60" />
                </div>
              </div>
              <div className="grid grid-cols-3 gap-2">
                <div className="relative">
                  <VoiceInput placeholder={t('placeholder.cardNo')} value={cardNo} onChange={(e) => setCardNo(e.target.value)} className="pr-10 bg-white/10 border-white/20 text-primary-foreground placeholder:text-primary-foreground/60" />
                </div>
                <VoiceInput placeholder={t('placeholder.boothNo')} value={boothNo} onChange={(e) => setBoothNo(e.target.value)} className="bg-white/10 border-white/20 text-primary-foreground placeholder:text-primary-foreground/60" />
                <VoiceInput placeholder={t('placeholder.srNo')} value={srNo} onChange={(e) => setSrNo(e.target.value)} className="bg-white/10 border-white/20 text-primary-foreground placeholder:text-primary-foreground/60" />
              </div>
            </>
          )}
          {searchType === 'voting-pending' && (
            <div className="grid grid-cols-1 gap-2">
              <VoiceInput placeholder="Search by Sr.No (e.g. 531,1,2,3)" value={srNo} onChange={(e) => setSrNo(e.target.value)} className="bg-white/10 border-white/20 text-primary-foreground placeholder:text-primary-foreground/60" />
            </div>
          )}
          {(searchType === 'age' || searchType === 'advanced-search') && (
            <div className="space-y-3">
              <div className="flex items-center gap-2">
                <span className="text-primary-foreground text-sm">{t('age.ageFrom')}</span>
                <Input placeholder={t('age.from')} type="number" value={ageFrom} onChange={(e) => setAgeFrom(e.target.value)} className="w-20 bg-white/10 border-white/20 text-primary-foreground" />
                <span className="text-primary-foreground text-sm">{t('age.to')}</span>
                <Input placeholder={t('age.to')} type="number" value={ageTo} onChange={(e) => setAgeTo(e.target.value)} className="w-20 bg-white/10 border-white/20 text-primary-foreground" />
              </div>
              <div className="flex gap-4">
                <label className="flex items-center gap-1 text-primary-foreground text-sm">
                  <input type="radio" name="gender" value="M" checked={gender === 'M'} onChange={(e) => setGender(e.target.value)} className="accent-primary" />
                  {t('age.male')}
                </label>
                <label className="flex items-center gap-1 text-primary-foreground text-sm">
                  <input type="radio" name="gender" value="F" checked={gender === 'F'} onChange={(e) => setGender(e.target.value)} className="accent-primary" />
                  {t('age.female')}
                </label>
                <label className="flex items-center gap-1 text-primary-foreground text-sm">
                  <input type="radio" name="gender" value="Both" checked={gender === 'Both'} onChange={(e) => setGender(e.target.value)} className="accent-primary" />
                  {t('age.both')}
                </label>
              </div>
            </div>
          )}

          {searchType === 'advanced-search' && (
            <div className="mt-6 grid grid-cols-2 md:grid-cols-3 lg:grid-cols-4 gap-4 animate-in fade-in slide-in-from-top-4 duration-200">

              <Select value={gender} onValueChange={setGender}>
                <SelectTrigger className="bg-white/10 border-white/20 text-primary-foreground">
                  <SelectValue placeholder={t('placeholder.gender')} />
                </SelectTrigger>
                <SelectContent>
                  <SelectItem value="Both">{t('placeholder.allGenders')}</SelectItem>
                  <SelectItem value="Male">{t('placeholder.male')}</SelectItem>
                  <SelectItem value="Female">{t('placeholder.female')}</SelectItem>
                </SelectContent>
              </Select>
              <VoiceInput placeholder={t('placeholder.caste')} value={caste} onChange={(e) => setCaste(e.target.value)} className="bg-white/10 border-white/20 text-primary-foreground placeholder:text-primary-foreground/60" />
              <VoiceInput placeholder={t('placeholder.society')} value={society} onChange={(e) => setSociety(e.target.value)} className="bg-white/10 border-white/20 text-primary-foreground placeholder:text-primary-foreground/60" />
              <VoiceInput placeholder={t('placeholder.nagar')} value={nagar} onChange={(e) => setNagar(e.target.value)} className="bg-white/10 border-white/20 text-primary-foreground placeholder:text-primary-foreground/60" />
              <Select value={favour} onValueChange={setFavour}>
                <SelectTrigger className="bg-white/10 border-white/20 text-primary-foreground">
                  <SelectValue placeholder={t('placeholder.favourStatus')} />
                </SelectTrigger>
                <SelectContent>
                  <SelectItem value="all">{t('placeholder.allStatus')}</SelectItem>
                  {partyOptions.map(opt => (
                    <SelectItem key={opt.value} value={opt.value}>{opt.label}</SelectItem>
                  ))}
                </SelectContent>
              </Select>
              <VoiceInput placeholder={t('placeholder.address')} value={address} onChange={(e) => setAddress(e.target.value)} className="col-span-2 md:col-span-2 bg-white/10 border-white/20 text-primary-foreground placeholder:text-primary-foreground/60" />
            </div>
          )}

          <div className="flex gap-2">
            <Button variant="secondary" size="sm" className="flex-1" onClick={handleReset}>{t('action.reset')}</Button>
            <Button variant="secondary" size="sm" className="flex-1" onClick={handleSearch}>{t('action.search')}</Button>
          </div>

          {(['name', 'alphabetical', 'booth-voters', 'address-voters', 'familyslip', 'caste', 'caste-voters', 'favour', 'favour-voters', 'society-voters', 'nagar-voters', 'education-voters', 'profession-voters', 'dead', 'birthday', 'castallocation-voters', 'voting-pending', 'voting-complete', 'advanced-search', 'sendMessage', 'family-voters', 'add-family-member'].includes(searchType)) && (
            <div className="flex gap-2">
              <Select value={selectedBooth} onValueChange={setSelectedBooth}>
                <SelectTrigger className="bg-white/10 border-white/20 text-primary-foreground">
                  <SelectValue placeholder={t('search.allACNumbers')} />
                </SelectTrigger>
                <SelectContent>
                  <SelectItem value="all">{t('search.allACNumbers')}</SelectItem>
                  {allAcNumbers.map(acNo => (
                    <SelectItem key={acNo} value={acNo}>AC {acNo}</SelectItem>
                  ))}
                </SelectContent>
              </Select>

              <Select value={selectedAge} onValueChange={setSelectedAge}>
                <SelectTrigger className="bg-white/10 border-white/20 text-primary-foreground">
                  <SelectValue placeholder={t('age.allAges')} />
                </SelectTrigger>
                <SelectContent>
                  <SelectItem value="all">{t('age.allAges')}</SelectItem>
                  <SelectItem value="18-25">{t('age.18to25')}</SelectItem>
                  <SelectItem value="26-40">{t('age.26to40')}</SelectItem>
                  <SelectItem value="41-60">{t('age.41to60')}</SelectItem>
                  <SelectItem value="60-100">{t('age.60plus')}</SelectItem>
                </SelectContent>
              </Select>
            </div>
          )}
        </div>
      </div>

      {/* Results - Scrollable */}
      <div
        className="p-4 flex-1 overflow-y-auto"
      >
        <div className="flex items-center justify-between mb-4">
          <div className="flex items-center gap-2">
            <Badge variant="secondary" className="bg-primary/10 text-primary">
              {(propVoters || searchType === 'duplicate' ? filteredVoters.length : totalCount)} {t('search.results')}
            </Badge>
          </div>
          <div className="flex items-center gap-2">
            {searchType === 'family-voters' && (
              <Button
                variant="outline"
                size="sm"
                onClick={() => setIsEditMode(!isEditMode)}
                className="btn-secondary"
              >
                {isEditMode ? 'Cancel' : 'Edit'}
              </Button>
            )}
            <Button
              variant="outline"
              size="sm"
              onClick={handleExport}
              className="btn-secondary"
            >
              <Download className="w-4 h-4 mr-2" />
              {t('search.export')}
            </Button>
          </div>
        </div>

        {isEditMode && searchType === 'family-voters' && (
          <div className="flex gap-2 mb-4">
            <Button
              variant="destructive"
              size="sm"
              disabled={selectedVoterIds.length === 0}
              onClick={() => handleDeleteVoters(selectedVoterIds)}
            >
              Delete Selected ({selectedVoterIds.length})
            </Button>
            <Button
              variant="default"
              size="sm"
              onClick={onAddMember}
            >
              Add Family Member
            </Button>
          </div>
        )}

        <div className="space-y-4">
          {searchType === 'booth' ? (
            // Booth list view
            <div className="space-y-2">
              {Array.from(new Set(displayVoters.map(v => v.boothNo).filter(Boolean))).sort().map((boothNo, index) => {
                const voterCount = displayVoters.filter(v => v.boothNo === boothNo).length;
                return (
                  <Card key={boothNo} className="card-elevated border-border cursor-pointer hover:shadow-lg transition-shadow">
                    <div className="p-4">
                      <div className="flex items-center justify-between">
                        <div>
                          <div className="font-semibold text-lg">{index + 1}</div>
                          <div className="text-sm text-muted-foreground">
                            AC {boothNo} - Booth Address
                          </div>
                        </div>
                        <div className="text-right">
                          <div className="font-bold text-lg">{voterCount}</div>
                          <div className="text-xs text-muted-foreground">Total: {voterCount}</div>
                        </div>
                      </div>
                    </div>
                  </Card>
                );
              })}
            </div>
          ) : (
            // Voter list view (paginated when not propVoters)
            filteredVoters.map((voter) => {
              const voterData = fetchedVoters.find(v => v.id === voter.id);
              const isSelected = selectedVoterIds.includes(voter.id);

              const handleCardClick = async (e: React.MouseEvent) => {
                if (isEditMode && searchType === 'family-voters') {
                  handleVoterSelectionToggle(voter.id);
                } else if (['familyslip', 'favour', 'name-wise-selection', 'sendMessage', 'voting-pending', 'add-family-member', 'assign-party-worker'].includes(searchType)) {
                  handleVoterSelectionToggle(voter.id);
                } else if (onVoterSelect && voterData) {
                  // Fetch latest details on demand to avoid loading everything upfront
                  try {
                    setLoadingIds(prev => new Set(prev).add(voter.id));
                    const { data, error } = await supabase.from('voters').select('*').eq('id', voter.id).single();
                    if (!error && data) {
                      onVoterSelect(data);
                    } else if (voterData) {
                      onVoterSelect(voterData);
                    }
                  } finally {
                    setLoadingIds(prev => {
                      const next = new Set(prev);
                      next.delete(voter.id);
                      return next;
                    });
                  }
                }
              };
              return (
                <Card key={voter.id} className={`card-elevated border-border cursor-pointer hover:shadow-lg transition-shadow ${isSelected ? 'border-2 border-primary' : ''}`} onClick={(e) => handleCardClick(e)}>
                  <div className="p-4">
                    <div className="flex items-start gap-4">
                      {/* Profile Photo */}
                      <div className="w-16 h-20 bg-primary rounded-lg flex items-center justify-center text-white font-semibold">
                        {voter.name.charAt(0)}
                      </div>

                      {/* Voter Info */}
                      <div className="flex-1">
                        <div className="flex items-start justify-between mb-2">
                          <div>
                            <h3 className="font-bold text-lg text-foreground">{voter.name}</h3>
                            <div className="text-base font-bold text-foreground">
                              {language === 'mr' ? 'अनुक्रमांक' : 'Serial No'} : {voterData?.slnoinpart || ''}
                            </div>
                            <div className="text-base font-bold text-foreground">
                              {voter.gender || ''} / {voter.age || ''}
                            </div>
                          </div>
                          {isEditMode && searchType === 'family-voters' ? (
                            <div className={`w-6 h-6 rounded-md flex items-center justify-center border-2 ${isSelected ? 'bg-primary border-primary' : 'border-gray-300'}`}>
                              {isSelected && <CheckCircle className="w-4 h-4 text-white" />}
                            </div>
                          ) : ['familyslip', 'favour', 'name-wise-selection', 'sendMessage', 'add-family-member', 'assign-party-worker'].includes(searchType) ? (
                            <div className={`w-6 h-6 rounded-md flex items-center justify-center border-2 ${isSelected ? 'bg-primary border-primary' : 'border-gray-300'}`}>
                              {isSelected && <CheckCircle className="w-4 h-4 text-white" />}
                            </div>
                          ) : (
                            <div className="w-3 h-3 bg-success rounded-full"></div>
                          )}
                        </div>

                        <div className="space-y-1 text-sm">
                          <div className="text-foreground font-bold">
                            <span className="font-bold">{t('voter.address')}: </span>
                            <span>{voter.address}</span>
                          </div>
                          <div className="text-foreground font-bold">
                            <span className="font-bold">{t('voter.houseNo')}: </span>
                            <span>{voter.house_number}</span>
                          </div>
                          <div className="text-foreground font-bold">
                            {voterData?.ac_no || ''} / {voterData?.part_no || ''} / {voterData?.new_sr_no || ''}
                          </div>
                          <div className="text-foreground font-bold">
                            <span className="font-bold">{t('voter.mobile')}: </span>
                            <span>{voter.mobile || ''}</span>
                          </div>
                          <div className="text-foreground font-bold">
                            <span className="font-bold">{t('voter.cardNo')}: </span>
                            <span>{voter.cardNo}</span>
                          </div>
                          {searchType === 'family-voters' && (voterData?.relation_full_name || voterData?.relation_full_name_l1) && (
                            <div className="text-muted-foreground">
                              <span className="font-medium text-foreground">{t('voter.relation')} </span>
                              <span>{language === 'mr' ? (voterData.relation_full_name || voterData.relation_full_name_l1) : (voterData.relation_full_name_l1 || voterData.relation_full_name)} ({voterData.relation_type || 'Unknown'})</span>
                            </div>
                          )}
                          {loadingIds.has(voter.id) && (
                            <div className="text-xs text-muted-foreground">Loading details…</div>
                          )}
                        </div>
                        <Button
                          variant="ghost"
                          size="sm"
                          className="text-primary hover:text-primary-dark hover:bg-primary/10"
                          onClick={() => {
                            if (searchType === 'special-voter-selection' && onSpecialVoterAdd) {
                              onSpecialVoterAdd(voter);
                            } else if (searchType === 'assign-party-worker' && onAssignPartyWorker) {
                              onAssignPartyWorker(voter);
                            } else if (onVoterSelect) {
                              onVoterSelect(voter);
                            } else {
                              // Default behavior if no handler
                            }
                          }}
                        >
                          {searchType === 'special-voter-selection' || searchType === 'assign-party-worker' ? (
                            <>
                              <UserPlus className="w-4 h-4 mr-1" />
                              {searchType === 'assign-party-worker' ? t('action.assign') : t('action.add')}
                            </>
                          ) : (
                            t('action.viewDetails')
                          )}
                        </Button>
                      </div>
                    </div>
                  </div>
                </Card>
              );
            })
          )}
        </div>

        {!propVoters && (searchType !== 'alphabetical' && searchType !== 'duplicate') && (
          <div className="mt-4 flex items-center justify-between">
            <div className="text-sm text-muted-foreground">
              {totalCount > 0 && (
                <span>
                  Showing {Math.min((page - 1) * pageSize + 1, totalCount)}-
                  {Math.min(page * pageSize, totalCount)} of {totalCount}
                </span>
              )}
            </div>
            <div className="flex items-center gap-2">
              <Select value={String(pageSize)} onValueChange={(v) => { setPageSize(Number(v)); setPage(1); }}>
                <SelectTrigger className="w-[100px]">
                  <SelectValue placeholder="Page Size" />
                </SelectTrigger>
                <SelectContent>
                  <SelectItem value="25">25</SelectItem>
                  <SelectItem value="50">50</SelectItem>
                  <SelectItem value="100">100</SelectItem>
                </SelectContent>
              </Select>
              <Button variant="outline" size="sm" disabled={page === 1 || loading} onClick={() => setPage((p) => Math.max(1, p - 1))}>Prev</Button>
              <Button variant="outline" size="sm" disabled={page * pageSize >= totalCount || loading} onClick={() => setPage((p) => p + 1)}>Next</Button>
            </div>
          </div>
        )}

        {/* Show message for alphabetical and name search types (all data shown) */}
        {!propVoters && (searchType === 'alphabetical') && (
          <div className="mt-4 text-center">
            <div className="text-sm text-muted-foreground">
              Showing all {filteredVoters.length} candidates organized alphabetically
            </div>
          </div>
        )}


        {loading && filteredVoters.length === 0 && (
          <div className="space-y-3">
            {Array.from({ length: 5 }).map((_, index) => (
              <Card key={`skeleton-${index}`} className="card-elevated p-4 border-border">
                <div className="flex items-start gap-4">
                  <Skeleton className="w-16 h-20 rounded-lg" />
                  <div className="flex-1 space-y-2">
                    <Skeleton className="h-6 w-48" />
                    <Skeleton className="h-4 w-full max-w-md" />
                    <Skeleton className="h-4 w-32" />
                  </div>
                  <Skeleton className="h-10 w-24" />
                </div>
              </Card>
            ))}
          </div>
        )}

        {!loading && filteredVoters.length === 0 ? (
          <div className="text-center py-12">
            <Search className="w-12 h-12 text-muted-foreground mx-auto mb-4" />
            <h3 className="text-lg font-semibold text-foreground mb-2">{t('search.noResults')}</h3>
            <p className="text-muted-foreground">{t('search.adjustCriteria')}</p>
          </div>
        ) : propVoters ? null : null}
      </div>

      {/* QR Scanner Modal */}
      {showScanner && <QrScanner onScanSuccess={(text) => {
        setCardNo(text);
        setShowScanner(false);
        toast({ title: 'QR Scanned', description: `Card number set to: ${text}` });
      }} onClose={() => setShowScanner(false)} />}


    </div>
  );
};

const QrScanner = ({ onScanSuccess, onClose }: { onScanSuccess: (decodedText: string) => void, onClose: () => void }) => {
  const scannerRef = useRef<Html5QrcodeScanner | null>(null);

  useEffect(() => {
    const scanner = new Html5QrcodeScanner(
      "qr-reader-container",
      {
        fps: 10,
        qrbox: { width: 250, height: 250 },
        rememberLastUsedCamera: true,
      },
      /* verbose= */ false
    );
    scannerRef.current = scanner;

    const handleSuccess = (decodedText: string) => {
      onScanSuccess(decodedText);
    };

    const handleError = (error: string) => {
      // console.warn(`QR scan error: ${error}`);
    };

    scanner.render(handleSuccess, handleError);

    return () => {
      scanner.clear().catch(error => {
        console.error("Failed to clear QR scanner.", error);
      });
    };
  }, [onScanSuccess]);

  return (
    <div className="fixed inset-0 bg-black/80 flex flex-col items-center justify-center z-50 p-4">
      <div id="qr-reader-container" className="w-full max-w-sm bg-white p-4 rounded-lg" />
      <Button onClick={onClose} variant="secondary" className="mt-4">Cancel</Button>
    </div>
  );
};

export default SearchView;