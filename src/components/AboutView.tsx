import { Card } from '@/components/ui/card';
import { Button } from '@/components/ui/button';
import { Badge } from '@/components/ui/badge';
import {
  ArrowLeft, Info, Users, Shield, Globe, Heart,
  Mail, Phone, MapPin, ExternalLink, Star
} from 'lucide-react';
import { useLanguage } from '@/contexts/LanguageContext';

interface AboutViewProps {
  onBack: () => void;
}

const AboutView = ({ onBack }: AboutViewProps) => {
  const { t, language } = useLanguage();
  const isMarathi = language === 'mr';

  const softwareList = isMarathi
    ? ['चाणक्य', 'ऑटो डायल', 'ऑनलाईन ऑफिस']
    : ['Chanakya', 'Auto Dial', 'Online Office'];

  const contactNumbers = ['8788114603', '7774035759', '7744907807'];

  return (
    <div className="min-h-screen bg-background">
      {/* Header */}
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
          <h1 className="text-lg font-semibold">{isMarathi ? 'आमच्याबद्दल' : 'About Us'}</h1>
        </div>
      </div>

      <div className="p-4 space-y-6 pb-24">
        {/* Company Info */}
        <Card className="card-elevated p-6 border-border text-center">
          <div className="w-32 h-32 mx-auto mb-4 flex items-center justify-center">
            <img
              src="/brand logo.png"
              alt="Krishna Consultant Logo"
              className="w-full h-full object-contain"
            />
          </div>
          <h2 className="text-2xl font-bold text-foreground mb-2">
            {isMarathi ? 'कृष्णा कन्सल्टंट, पुणे' : 'Krishna Consultant, Pune'}
          </h2>
          <div className="flex justify-center items-center gap-1 mb-4">
            <Star className="w-4 h-4 text-yellow-500 fill-current" />
            <Star className="w-4 h-4 text-yellow-500 fill-current" />
            <Star className="w-4 h-4 text-yellow-500 fill-current" />
            <Star className="w-4 h-4 text-yellow-500 fill-current" />
            <Star className="w-4 h-4 text-yellow-500 fill-current" />
            <span className="ml-2 text-sm text-muted-foreground">
              {isMarathi ? '30+ वर्षांचा अनुभव' : '30+ Years Experience'}
            </span>
          </div>
        </Card>

        {/* Main Description */}
        <Card className="card-elevated p-6 border-border">
          <h3 className="text-lg font-semibold mb-4 flex items-center gap-2">
            <Info className="w-5 h-5 text-primary" />
            {isMarathi ? 'आमच्याबद्दल' : 'About Us'}
          </h3>
          <div className="space-y-4 text-muted-foreground">
            {isMarathi ? (
              <>
                <p>
                  गेल्या <strong>३० वर्षांपासून</strong> खासदार, आमदार, नगरसेवक तसेच विविध राजकीय पदांवर काम करणाऱ्या लोकप्रतिनिधींना सल्ला आणि सेवा पुरवण्याचा आमचा समृद्ध अनुभव आहे.
                </p>
                <p>
                  आजवर <strong>१५०० पेक्षा अधिक उमेदवारांना</strong> विजयाची दिशा दाखवण्याचे कार्य आम्ही यशस्वीरीत्या केले आहे.
                </p>
                <p>
                  आमचे कार्यक्षेत्र <strong>सहा राज्यांपर्यंत</strong> विस्तारले असून, आधुनिक तंत्रज्ञानाचा वापर करून राजकीय मोहिमांसाठी प्रभावी उपाययोजना तयार करण्यामध्ये आम्ही अग्रस्थानी आहोत.
                </p>
              </>
            ) : (
              <>
                <p>
                  For the past <strong>30 years</strong>, Krishna Consultant has been a trusted name offering strategic advice and professional services to Members of Parliament, MLAs, Corporators, and political leaders across India.
                </p>
                <p>
                  We have successfully guided over <strong>1500 candidates</strong> in their election journeys.
                </p>
                <p>
                  Our operations span across <strong>six states</strong>, delivering advanced and technology-driven solutions for modern political campaigns.
                </p>
              </>
            )}
          </div>
        </Card>

        {/* Software Solutions */}
        <Card className="card-elevated p-6 border-border">
          <h3 className="text-lg font-semibold mb-4 flex items-center gap-2">
            <Globe className="w-5 h-5 text-primary" />
            {isMarathi ? 'आमची सॉफ्टवेअर्स' : 'Our Software Solutions'}
          </h3>
          <p className="text-muted-foreground mb-4">
            {isMarathi
              ? 'देशातील राजकारण्यांसाठी पहिली तीन सॉफ्टवेअर्स तयार करण्याचा मान कृष्णा कन्सल्टंटला मिळाला आहे:'
              : "Krishna Consultant proudly holds the distinction of creating India's first three software solutions designed exclusively for political leaders:"}
          </p>
          <div className="grid grid-cols-1 md:grid-cols-3 gap-3">
            {softwareList.map((software, index) => (
              <div key={index} className="text-center p-4 bg-primary/10 rounded-lg border-2 border-primary/20">
                <div className="font-bold text-primary text-lg">{software}</div>
              </div>
            ))}
          </div>
        </Card>

        {/* Services */}
        <Card className="card-elevated p-6 border-border">
          <h3 className="text-lg font-semibold mb-4 flex items-center gap-2">
            <Heart className="w-5 h-5 text-destructive" />
            {isMarathi ? 'आमच्या सेवा' : 'Our Services'}
          </h3>
          <p className="text-muted-foreground">
            {isMarathi
              ? 'निवडणुकीतील सर्व प्रकारच्या सेवा, डेटा व्यवस्थापन, रणनीती नियोजन, प्रचार प्रणालीकरण, बूथ व्यवस्थापनपासून ते डिजिटल मोहीमपर्यंत— सर्व सुविधा आम्ही एकाच छताखाली उपलब्ध करून देतो.'
              : 'From data management, booth planning, election strategy, and ground-level campaign execution to digital outreach— we provide end-to-end election services under one roof.'}
          </p>
        </Card>

        {/* Contact Information */}
        <Card className="card-elevated p-6 border-border">
          <h3 className="text-lg font-semibold mb-4 flex items-center gap-2">
            <Phone className="w-5 h-5 text-primary" />
            {isMarathi ? 'संपर्क' : 'Contact Us'}
          </h3>
          <div className="space-y-3">
            {contactNumbers.map((number, index) => (
              <div key={index} className="flex items-center gap-3">
                <Phone className="w-5 h-5 text-primary" />
                <a
                  href={`tel:${number}`}
                  className="font-medium text-foreground hover:text-primary transition-colors"
                >
                  {number}
                </a>
              </div>
            ))}
            <div className="flex items-center gap-3 mt-4">
              <MapPin className="w-5 h-5 text-primary" />
              <div>
                <div className="font-medium text-foreground">
                  {isMarathi ? 'कार्यालय' : 'Office'}
                </div>
                <div className="text-sm text-muted-foreground">
                  {isMarathi ? 'पुणे, महाराष्ट्र' : 'Pune, Maharashtra'}
                </div>
              </div>
            </div>
          </div>
        </Card>

        {/* Footer */}
        <div className="text-center py-4 text-sm text-muted-foreground">
          <p>© 2025 {isMarathi ? 'कृष्णा कन्सल्टंट' : 'Krishna Consultant'}. {isMarathi ? 'सर्व हक्क राखीव.' : 'All rights reserved.'}</p>
        </div>
      </div>
    </div>
  );
};

export default AboutView;