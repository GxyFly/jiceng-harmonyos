import galleryMotionTests from './GalleryMotion.test';
import ledgerDashboardTests from './LedgerDashboard.test';
import salaryCsvTests from './SalaryCsv.test';
import travelTests from './Travel.test';

export default function testsuite() {
  galleryMotionTests();
  ledgerDashboardTests();
  salaryCsvTests();
  travelTests();
}
