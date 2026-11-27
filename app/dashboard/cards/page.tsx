import { requireStudent } from '@/lib/auth';
import { CardDeck } from './deck';

export default async function Cards() {
  const { db, user } = await requireStudent();
  const [cards, favourites] = await Promise.all([
    db.from('conversation_cards').select('id,question,category').eq('active',true).order('category').order('question'),
    db.from('favourite_cards').select('card_id').eq('user_id',user.id)
  ]);
  if (cards.error || favourites.error) throw new Error('Unable to load conversation cards');
  return <><header className="dash-heading"><h1>Conversation cards.</h1></header>
    <CardDeck cards={cards.data} saved={favourites.data.map(row=>row.card_id)}/></>;
}
