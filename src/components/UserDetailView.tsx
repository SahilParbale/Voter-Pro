import { useState, useEffect, useMemo, useRef } from 'react';
import { Card } from '@/components/ui/card';
import { Button } from '@/components/ui/button';
import { Input } from '@/components/ui/input';
import { Label } from '@/components/ui/label';
import { Select, SelectContent, SelectItem, SelectTrigger, SelectValue } from '@/components/ui/select';
import {
  ArrowLeft, MessageSquare, Phone, Printer, MessageCircle,
  Users, Volume2, Bluetooth,
  Save, Plus, Image, Video, Power
} from 'lucide-react';
import { supabase } from "@/integrations/supabase/client";
import { toast } from '@/hooks/use-toast';
import { useLanguage } from '@/contexts/LanguageContext';

interface UserDetailViewProps {
  voter: any;
  onBack: () => void;
}

const UserDetailView = ({ voter, onBack }: UserDetailViewProps) => {
  const { t, language } = useLanguage();

  const voterName = useMemo(() => {
    if (!voter) return 'Unknown';
    const isMarathi = language === 'mr';
    return isMarathi
      ? (voter.applicant_full_name || voter.applicant_full_name_l1 || [voter.applicant_first_name, voter.applicant_last_name].filter(Boolean).join(' ') || 'Unknown')
      : (voter.applicant_full_name_l1 || voter.applicant_full_name || [voter.applicant_first_name_l1, voter.applicant_last_name_l1].filter(Boolean).join(' ') || 'Unknown');
  }, [voter, language]);

  const voterAddress = useMemo(() => {
    if (!voter) return '';
    const isMarathi = language === 'mr';
    return isMarathi
      ? (voter.v_address || voter.booth_address || voter.v_address_l1 || voter.booth_address_l1 || '')
      : (voter.v_address_l1 || voter.booth_address_l1 || voter.v_address || voter.booth_address || '');
  }, [voter, language]);

  const [showSmsModal, setShowSmsModal] = useState(false);
  const [smsMobileNumber, setSmsMobileNumber] = useState('+91');
  const [uploadedImage, setUploadedImage] = useState<string | null>(voter?.photo_url || null);

  const imageInputRef = useRef<HTMLInputElement>(null);
  const fileInputRef = useRef<HTMLInputElement>(null);

  const [isWhatsApp, setIsWhatsApp] = useState(false);
  const [isVisited, setIsVisited] = useState(true);
  const [formData, setFormData] = useState({
    mobileNo: voter?.mobile_number || '',
    partyWorker: voter?.party_worker || '',
    caste: voter?.caste || '',
    nagar: voter?.nagar || '',
    society: voter?.society || '',
    role: voter?.role || 'Select options',
    dead: voter?.is_dead ? 'Yes' : 'No',
    favor: voter?.favor_status || '',
    address: voterAddress || '',
    education: voter?.education || '',
    profession: voter?.profession || ''
  });

  useEffect(() => { // This useEffect seems redundant with the useState initializer, but we'll update it for consistency.
    setFormData({
      mobileNo: voter?.mobile_number || '',
      partyWorker: voter?.party_worker || '',
      caste: voter?.caste || '',
      nagar: voter?.nagar || '',
      society: voter?.society || '',
      role: voter?.role || 'Select options',
      dead: voter?.is_dead ? 'Yes' : 'No',
      favor: voter?.favor_status || '',
      address: voterAddress || '',
      education: voter?.education || '',
      profession: voter?.profession || ''
    });
  }, [voter, voterAddress]);

  const handleInputChange = (field: string, value: string) => {
    setFormData(prev => ({ ...prev, [field]: value }));
  };

  const handleSave = async () => {
    try {
      const updates = {
        mobile_number: formData.mobileNo,
        party_worker: formData.partyWorker,
        caste: formData.caste,
        nagar: formData.nagar,
        society: formData.society,
        role: formData.role,
        is_dead: formData.dead === 'Yes',
        favor_status: formData.favor,
        v_address: formData.address,
        education: formData.education,
        profession: formData.profession
      };

      const { error } = await supabase
        .from('voters')
        .update(updates)
        .eq('id', voter.id);

      if (error) {
        toast({ title: 'Error', description: 'Failed to update voter details', variant: 'destructive' });
      } else {
        toast({ title: 'Success', description: 'Voter details updated successfully' });
      }
    } catch (err) {
      toast({ title: 'Error', description: 'Failed to update voter details', variant: 'destructive' });
    }
  };

  const handleSendSms = () => {
    const smsMessage = `विधानसभा मतदारसंघ निवडणूक - 2025

*बूथ नं* : ${voter?.ac_no || ''}-${voter?.part_no || ''}
*अनु क्र.* : ${voter?.slnoinpart || ''}
*नाव* : ${voterName}
*कार्ड नं* : ${voter?.epic_number || ''}
*मतदान केंद्र* : ${voter?.booth_address || voter?.booth_address_l1 || ''}`;

    const encodedMessage = encodeURIComponent(smsMessage);
    // This will open the default messaging app.
    window.location.href = `sms:${smsMobileNumber}?body=${encodedMessage}`;
    setShowSmsModal(false);
  };

  const handlePrint = (familySlip = false) => {
    const title = familySlip ? "Family Slip" : "Print Slip";
    const printContent = `
      <div style="font-family: Arial, sans-serif; padding: 20px;">
        <h3 style="text-align: center; margin: 0;">विधानसभा मतदारसंघ निवडणूक - 2025</h3>
        <hr>
        <p><b>बूथ नं :</b> ${voter?.ac_no || ''}-${voter?.part_no || ''}</p>
        <p><b>अनु क्र. :</b> ${voter?.slnoinpart || ''}</p>
        <p><b>नाव :</b> ${voterName}</p>
        <p><b>कार्ड नं :</b> ${voter?.epic_number || ''}</p>
        <p><b>मतदान केंद्र :</b> ${voter?.booth_address || voter?.booth_address_l1 || ''}</p>
        ${familySlip ? "<!-- Add other family members here for family slip -->" : ""}
      </div>
    `;

    const printWindow = window.open('', '_blank');
    if (printWindow) {
      printWindow.document.write(`
        <html>
          <head>
            <title>${title}</title>
            <style>
              @media print {
                body { margin: 0; }
                p { margin: 5px 0; }
              }
            </style>
          </head>
          <body>${printContent}</body>
        </html>
      `);
      printWindow.document.close();
      printWindow.focus();
      printWindow.print();
      printWindow.close();
    } else {
      toast({ title: 'Error', description: 'Could not open print window. Please disable pop-up blockers.', variant: 'destructive' });
    }
  };

  const handleBluetoothConnect = async () => {
    if (!navigator.bluetooth) {
      toast({
        title: 'Not Supported',
        description: 'Web Bluetooth is not supported on this browser or device.',
        variant: 'destructive',
      });
      return;
    }
    try {
      toast({
        title: 'Scanning for devices...',
        description: 'Please select your Bluetooth printer from the list.',
      });
      // This will open a browser prompt to select a Bluetooth device.
      const device = await navigator.bluetooth.requestDevice({
        acceptAllDevices: true, // Allows selection of any nearby device
      });
      toast({
        title: 'Device Selected',
        description: `You selected ${device.name || device.id}. If it's a printer, it should now be available in the print dialog.`,
      });
    } catch (error: any) {
      // Handle cases where the user cancels the prompt or an error occurs.
      if (error.name !== 'NotFoundError') {
        console.error('Bluetooth Error:', error);
        toast({ title: 'Bluetooth Error', description: 'Could not connect. Please ensure Bluetooth is on.', variant: 'destructive' });
      }
    }
  };

  const handleCall = () => {
    const mobileNumber = formData.mobileNo || voter?.mobile_number;
    if (mobileNumber) {
      window.location.href = `tel:${mobileNumber}`;
    } else {
      toast({ title: 'No Mobile Number', description: 'No mobile number is available for this voter.', variant: 'destructive' });
    }
  };

  const handleImageFileChange = (event: React.ChangeEvent<HTMLInputElement>) => {
    const file = event.target.files?.[0];
    if (file) {
      const imageUrl = URL.createObjectURL(file);
      setUploadedImage(imageUrl);
      // TODO: Implement actual upload to Supabase Storage and save URL to voter record.
      toast({ title: 'Image Selected', description: 'Image is ready to be saved with voter details.' });
    }
  };

  const handleGenericFileChange = (event: React.ChangeEvent<HTMLInputElement>) => {
    const file = event.target.files?.[0];
    if (file) {
      toast({ title: 'File Selected', description: `${file.name} has been selected.` });
    }
  };

  const handleWhatsAppSms = () => {
    const message = `विधानसभा मतदारसंघ निवडणूक - 2025
------------------------------------

*बूथ नं* : ${voter?.ac_no || ''}-${voter?.part_no || ''}
*अनु क्र.* : ${voter?.slnoinpart || ''}
*नाव* : ${voterName}
*कार्ड नं* : ${voter?.epic_number || ''}
*मतदान केंद्र* : ${voter?.booth_address || voter?.booth_address_l1 || ''}
*नाव* : ${voterName}
*कार्ड नं* : ${voter?.epic_number || ''}
*मतदान केंद्र* : ${voter?.booth_address || voter?.booth_address_l1 || ''}`;

    const encodedMessage = encodeURIComponent(message);
    const whatsappUrl = `https://wa.me/?text=${encodedMessage}`;

    window.open(whatsappUrl, '_blank');

    toast({ title: 'Opening WhatsApp', description: 'Candidate details are ready to be sent.' });
  };

  const handleWhatsAppImage = () => {
    // The image must be in the `public` folder of your project.
    // Note: Spaces in filenames should be URL-encoded to %20.
    const imageUrl = `${window.location.origin}/votor%20image.png`;
    const message = `विधानसभा मतदारसंघ निवडणूक - 2025
------------------------------------

*बूथ नं* : ${voter?.ac_no || ''}-${voter?.part_no || ''}
*अनु क्र.* : ${voter?.slnoinpart || ''}
*नाव* : ${voterName}
*कार्ड नं* : ${voter?.epic_number || ''}
*मतदान केंद्र* : ${voter?.booth_address || voter?.booth_address_l1 || ''}

${imageUrl}`;

    const encodedMessage = encodeURIComponent(message);
    const whatsappUrl = `https://wa.me/?text=${encodedMessage}`;
    window.open(whatsappUrl, '_blank');
    toast({ title: 'Opening WhatsApp', description: 'Details and image link are ready to be sent.' });
  };

  return (
    <>
      <input type="file" accept="image/*" ref={imageInputRef} onChange={handleImageFileChange} className="hidden" />
      <input type="file" ref={fileInputRef} onChange={handleGenericFileChange} className="hidden" />

      <div className="min-h-screen bg-background">
        {/* Header - Government Portal Style */}
        <div className="bg-primary text-white p-4 border-b border-primary-dark">
          <div className="flex items-center justify-between mb-4">
            <div className="flex items-center gap-3">
              <Button
                variant="ghost"
                size="sm"
                onClick={onBack}
                className="text-white hover:bg-white/10"
              >
                <ArrowLeft className="w-4 h-4" />
              </Button>
              <h1 className="text-lg font-semibold">{t('voter.detailsTitle')}</h1>
            </div>

            {/* Toggle Switches */}
            <div className="flex items-center gap-4">
              <div className="flex items-center gap-2">
                <span className="text-sm">{t('voter.whatsapp')}</span>
                <div className="flex items-center">
                  <button
                    className={`w-12 h-6 rounded-full transition-colors ${isWhatsApp ? 'bg-success' : 'bg-gray-400'}`}
                    onClick={() => setIsWhatsApp(!isWhatsApp)}
                  >
                    <div className={`w-5 h-5 bg-white rounded-full transition-transform ${isWhatsApp ? 'translate-x-6' : 'translate-x-1'}`} />
                  </button>
                </div>
              </div>
              <div className="flex items-center gap-2">
                <span className="text-sm">{t('voter.visited')}</span>
                <div className="flex items-center">
                  <button
                    className={`w-12 h-6 rounded-full transition-colors ${isVisited ? 'bg-success' : 'bg-gray-400'}`}
                    onClick={() => setIsVisited(!isVisited)}
                  >
                    <div className={`w-5 h-5 bg-white rounded-full transition-transform ${isVisited ? 'translate-x-6' : 'translate-x-1'}`} />
                  </button>
                </div>
              </div>
            </div>
          </div>

          {/* Action Buttons */}
          <div className="bg-secondary p-3">
            <div className="grid grid-cols-3 md:grid-cols-6 gap-2 mb-3">
              <Button size="sm" className="bg-primary text-white hover:bg-primary/90 text-xs flex flex-col items-center justify-center h-16 p-1" onClick={() => setShowSmsModal(true)}>
                <MessageSquare className="w-5 h-5 mb-1 text-white" />
                SMS
              </Button>
              <Button size="sm" className="bg-primary text-white hover:bg-primary/90 text-xs flex flex-col items-center justify-center h-16 p-1" onClick={handleWhatsAppSms}>
                <MessageCircle className="w-5 h-5 mb-1 text-white" />
                SMS
              </Button>
              <Button size="sm" className="bg-primary text-white hover:bg-primary/90 text-xs flex flex-col items-center justify-center h-16 p-1" onClick={handleWhatsAppImage}>
                <MessageCircle className="w-5 h-5 mb-1 text-white" />
                {t('voter.image')}
              </Button>
              <Button size="sm" className="bg-primary text-white hover:bg-primary/90 flex flex-col items-center justify-center h-16 p-1" onClick={() => imageInputRef.current?.click()}>
                <Image className="w-5 h-5 text-white" />
              </Button>
              <Button size="sm" className="bg-primary text-white hover:bg-primary/90 flex flex-col items-center justify-center h-16 p-1" onClick={() => fileInputRef.current?.click()}>
                <Volume2 className="w-5 h-5 text-white" />
              </Button>
              <Button size="sm" className="bg-primary text-white hover:bg-primary/90 flex flex-col items-center justify-center h-16 p-1" onClick={() => fileInputRef.current?.click()}>
                <Video className="w-5 h-5 text-white" />
              </Button>
            </div>
            <div className="grid grid-cols-3 md:grid-cols-6 gap-2">
              <Button size="sm" className="bg-primary text-white hover:bg-primary/90 flex flex-col items-center justify-center h-16 p-1" onClick={handleBluetoothConnect}>
                <Bluetooth className="w-5 h-5 text-white" />
              </Button>
              <Button size="sm" className="bg-primary text-white hover:bg-primary/90 text-xs flex flex-col items-center justify-center h-16 p-1" onClick={() => handlePrint(false)}>
                <Printer className="w-5 h-5 mb-1 text-white" />
                {t('voter.print')}
              </Button>
              <Button size="sm" className="bg-primary text-white hover:bg-primary/90 text-xs flex flex-col items-center justify-center h-16 p-1" onClick={() => handlePrint(true)}>
                <Printer className="w-5 h-5 mb-1 text-white" />
                {t('voter.familySlip')}
              </Button>
              <Button size="sm" className="bg-primary text-white hover:bg-primary/90 flex flex-col items-center justify-center h-16 p-1" onClick={handleCall}>
                <Phone className="w-5 h-5 text-white" />
              </Button>
              <Button size="sm" className="bg-primary text-white hover:bg-primary/90 flex flex-col items-center justify-center h-16 p-1">
                <Users className="w-5 h-5 text-white" />
              </Button>
              <Button size="sm" className="bg-primary text-white hover:bg-primary/90 flex flex-col items-center justify-center h-16 p-1" onClick={onBack}>
                <Power className="w-5 h-5 text-white" />
              </Button>
            </div>
            <div className="flex gap-2 mt-3">
              <Button size="sm" className="bg-primary text-white hover:bg-primary/90 flex-1">
                {t('voter.survey')}
              </Button>
              <Button size="sm" className="bg-primary text-white hover:bg-primary/90">
                ▼
              </Button>
              <Button size="sm" className="bg-primary text-white hover:bg-primary/90 flex-1" onClick={handleSave}>
                <Save className="w-4 h-4 mr-1 text-white" />
                {t('voter.save')}
              </Button>
            </div>
          </div>
        </div>

        {/* Voter Information */}
        <div className="p-4">
          <Card className="card-elevated p-4 border-border">
            <div className="flex items-start gap-4 mb-6">
              {/* Profile Photo - Government Blue */}
              {uploadedImage ? (
                <img src={uploadedImage} alt="Voter" className="w-20 h-24 object-cover" />
              ) : (
                <div className="w-20 h-24 bg-primary flex items-center justify-center text-white font-semibold text-2xl">
                  {voterName.charAt(0) || 'V'}
                </div>
              )}


              {/* Voter Details */}
              <div className="flex-1">
                <div className="space-y-2">
                  <div className="flex gap-4">
                    <span className="font-semibold">{t('voter.boothNo')}</span>
                    <span>{voter?.part_no || ''}</span>
                    <span className="font-semibold">{t('voter.srNo')}</span>
                    <span>{voter?.slnoinpart || ''}</span>
                  </div>
                  <div className="flex gap-4">
                    <span className="font-semibold">{t('voter.cardNo')}</span>
                    <span>{voter?.epic_number || ''}</span>
                    <span className="font-semibold">{t('voter.age')}</span>
                    <span>{voter?.age || ''}</span>
                  </div>
                  <div>
                    <span className="font-semibold">{t('voter.houseNo')}</span>
                    <span className="ml-2">{voter?.house_number || ''}</span>
                  </div>
                  <div>
                    <span className="font-semibold">{t('voter.name')}</span>
                    <span className="ml-2">{voterName}</span>
                  </div>
                  <div>
                    <span className="font-semibold">{t('voter.address')}</span>
                    <span className="ml-2">{voterAddress}</span>
                  </div>
                  <div>
                    <span className="font-semibold">{t('voter.boothName')}</span>
                    <span className="ml-2">{voter?.booth_address || voter?.booth_address_l1 || ''}</span>
                  </div>
                  <div>
                    <span className="font-semibold">{t('voter.partNo')}</span>
                    <span className="ml-2">{voter?.part_no || ''} / {voter?.slnoinpart || ''}</span>
                  </div>
                </div>
              </div>
            </div>

            {/* Editable Fields */}
            <div className="space-y-4">
              <div className="flex items-center justify-between border-b pb-2">
                <Label className="font-semibold min-w-[120px]">{t('voter.mobileNo')}</Label>
                <Input
                  value={formData.mobileNo}
                  onChange={(e) => handleInputChange('mobileNo', e.target.value)}
                  className="flex-1 mx-2"
                />
                <Button size="sm" variant="outline">
                  <Plus className="w-4 h-4" />
                </Button>
              </div>

              <div className="flex items-center justify-between border-b pb-2">
                <Label className="font-semibold min-w-[120px]">{t('voter.partyWorker')}</Label>
                <Input
                  value={formData.partyWorker}
                  onChange={(e) => handleInputChange('partyWorker', e.target.value)}
                  className="flex-1 mx-2"
                />
                <Button size="sm" variant="outline">
                  <Plus className="w-4 h-4" />
                </Button>
              </div>

              <div className="flex items-center justify-between border-b pb-2">
                <Label className="font-semibold min-w-[120px]">{t('voter.caste')}</Label>
                <Input
                  value={formData.caste}
                  onChange={(e) => handleInputChange('caste', e.target.value)}
                  className="flex-1 mx-2"
                />
                <Button size="sm" variant="outline">
                  <Plus className="w-4 h-4" />
                </Button>
              </div>

              <div className="flex items-center justify-between border-b pb-2">
                <Label className="font-semibold min-w-[120px]">{t('voter.nagar')}</Label>
                <Input
                  value={formData.nagar}
                  onChange={(e) => handleInputChange('nagar', e.target.value)}
                  className="flex-1 mx-2"
                />
                <Button size="sm" variant="outline">
                  <Plus className="w-4 h-4" />
                </Button>
              </div>

              <div className="flex items-center justify-between border-b pb-2">
                <Label className="font-semibold min-w-[120px]">{t('voter.society')}</Label>
                <Input
                  value={formData.society}
                  onChange={(e) => handleInputChange('society', e.target.value)}
                  className="flex-1 mx-2"
                />
                <Button size="sm" variant="outline">
                  <Plus className="w-4 h-4" />
                </Button>
              </div>

              <div className="flex items-center justify-between border-b pb-2">
                <Label className="font-semibold min-w-[120px]">{t('voter.favor')}</Label>
                <Input
                  value={formData.favor}
                  onChange={(e) => handleInputChange('favor', e.target.value)}
                  className="flex-1 mx-2"
                />
                <Button size="sm" variant="outline">
                  <Plus className="w-4 h-4" />
                </Button>
              </div>

              <div className="flex items-center justify-between border-b pb-2">
                <Label className="font-semibold min-w-[120px]">{t('voter.education')}</Label>
                <Input
                  value={formData.education}
                  onChange={(e) => handleInputChange('education', e.target.value)}
                  className="flex-1 mx-2"
                  placeholder="Enter education level"
                />
                <Button size="sm" variant="outline">
                  <Plus className="w-4 h-4" />
                </Button>
              </div>

              <div className="flex items-center justify-between border-b pb-2">
                <Label className="font-semibold min-w-[120px]">{t('voter.profession')}</Label>
                <Input
                  value={formData.profession}
                  onChange={(e) => handleInputChange('profession', e.target.value)}
                  className="flex-1 mx-2"
                  placeholder="Enter profession"
                />
                <Button size="sm" variant="outline">
                  <Plus className="w-4 h-4" />
                </Button>
              </div>

              <div className="flex items-center justify-between border-b pb-2">
                <Label className="font-semibold min-w-[120px]">{t('voter.newAddress')}</Label>
                <Input
                  value={formData.address}
                  onChange={(e) => handleInputChange('address', e.target.value)}
                  className="flex-1 mx-2"
                />
                <Button size="sm" variant="outline">
                  <Plus className="w-4 h-4" />
                </Button>
              </div>

              <div className="flex items-center justify-between">
                <Label className="font-semibold min-w-[120px]">{t('voter.role')}</Label>
                <Select value={formData.role} onValueChange={(value) => handleInputChange('role', value)}>
                  <SelectTrigger className="flex-1 mx-2">
                    <SelectValue placeholder="Select options" />
                  </SelectTrigger>
                  <SelectContent>
                    <SelectItem value="polling_agent">Polling Agent</SelectItem>
                    <SelectItem value="booth_coordinator">Booth Coordinator</SelectItem>
                    <SelectItem value="party_worker">Party Worker</SelectItem>
                    <SelectItem value="page_president">Page President</SelectItem>
                    <SelectItem value="booth_president">Booth President</SelectItem>
                    <SelectItem value="social_media_team">Social Media Team</SelectItem>
                    <SelectItem value="well_wisher">Well Wisher</SelectItem>
                    <SelectItem value="political_leader">Political Leader</SelectItem>
                    <SelectItem value="community_member">Community Member</SelectItem>
                    <SelectItem value="local_business_person">Local Business Person</SelectItem>
                    <SelectItem value="society_community_member">Society Community Member</SelectItem>
                    <SelectItem value="other">Other</SelectItem>
                  </SelectContent>
                </Select>
                <Button size="sm" variant="outline">▼</Button>
              </div>
            </div>

            {/* Dead Status */}
            <div className="mt-6 flex items-center gap-4">
              <span className="font-semibold">{t('voter.dead')}</span>
              <div className="flex gap-4">
                <label className="flex items-center gap-2">
                  <input
                    type="radio"
                    name="dead"
                    value="No"
                    checked={formData.dead === 'No'}
                    onChange={(e) => handleInputChange('dead', e.target.value)}
                    className="accent-blue-600"
                  />
                  {t('voter.no')}
                </label>
                <label className="flex items-center gap-2">
                  <input
                    type="radio"
                    name="dead"
                    value="Yes"
                    checked={formData.dead === 'Yes'}
                    onChange={(e) => handleInputChange('dead', e.target.value)}
                    className="accent-blue-600"
                  />
                  {t('voter.yes')}
                </label>
              </div>
            </div>

            {/* Action Buttons */}
            <div className="mt-6 flex gap-2">
              <Button className="flex-1 bg-blue-600 hover:bg-blue-700">
                {t('voter.readGoogleLocation')}
              </Button>
              <Button variant="outline" className="bg-blue-600 text-white hover:bg-blue-700">
                ◇
              </Button>
            </div>


          </Card>
        </div>

        {/* SMS Modal */}
        {showSmsModal && (
          <div className="fixed inset-0 bg-black/50 flex items-center justify-center z-50 p-4">
            <Card className="w-full max-w-sm p-6 bg-white">
              <h3 className="text-lg font-semibold mb-4">{t('voter.sendSms')}</h3>
              <div className="space-y-4">
                <div>
                  <Label htmlFor="sms-mobile">{t('voter.mobileNumber')}</Label>
                  <Input
                    id="sms-mobile"
                    value={smsMobileNumber}
                    onChange={(e) => setSmsMobileNumber(e.target.value)}
                    placeholder="+91"
                  />
                </div>
                <div className="flex justify-end gap-2">
                  <Button variant="outline" onClick={() => setShowSmsModal(false)}>{t('voter.cancel')}</Button>
                  <Button onClick={handleSendSms}>{t('voter.send')}</Button>
                </div>
              </div>
            </Card>
          </div>
        )}
      </div>
    </>
  );
};

export default UserDetailView;