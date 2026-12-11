import { screen } from '@testing-library/react-native';
import { renderWithProviders } from '@/test/render';
import { HomeScreen } from './HomeScreen';

describe('HomeScreen', () => {
  it('서비스 이름을 보여 준다', () => {
    renderWithProviders(<HomeScreen />);

    expect(screen.getByRole('heading', { name: 'Couple' })).toBeOnTheScreen();
  });
});
