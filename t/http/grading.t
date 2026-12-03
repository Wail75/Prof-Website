use utf8;
use open qw(:std :encoding(UTF-8));

# NOTE this a first long test suite to test the most important features of quiz creation and play

use Mojo::Base -strict;
use Test::More;
use Test::Mojo;

use Mojolicious::Plugin::Config;


# use a test configuration file
my $configuration_test_file = './TEST-profweb.conf';

# TODO not very solid, try to use Mojolicious::Plugin::Config to read the file
my $test_config = require $configuration_test_file;
my $t           = Test::Mojo->new('Profweb', $test_config);

# use a test database, recreate it each time
$t->app->pg->migrations->migrate(0)->migrate();

my $MAX_REDIRECTS = 3;
$t->ua->max_redirects($MAX_REDIRECTS);

### Map of the site for testing

my $register_form    = '/';
my $register_page    = '/register';
my $login_form       = '/';
my $login_page       = '/login';
my $logout_page      = '/logout';
my $dashboard_page   = '/dashboard';
my $respond_page     = "/respond-question";
my $author_page      = '/author';
my $add_quiz_page    = "$author_page/add-quiz";
my $update_quiz_page = "$author_page/update-quiz";
my $delete_quiz_page = "$author_page/delete-quiz";
my $add_item_page    = "$author_page/add-new-item-to-quiz";
my $update_item_page = "$author_page/update-item";
my $delete_item_page = "$author_page/delete-item";
my $do_quiz_page     = 'quizs';

my $name  = 'wailtest1';
my $name2 = 'wailtest2';
my $pwd   = 'liaw12345';
my $pwd2  = 'liawk3212345';
my ($quiz1_name, $quiz2_name, $quiz3_name, $quiz4_name) = ('Test quiz été', 'Autumn', '0', '1');

my ($question1, $answer1) = ('Quèsaco?', 'τίποτα');
my ($question2, $answer2) = ('Bonjour?', 'Bonjour!');
my ($question3, $answer3) = ('Pockets?', 'Birthday present');
my ($question4, $answer4) = ('1 - 1',    '0');
my ($question5, $answer5) = ('1 + 1',    '2');
my ($question6, $answer6) = ('Oui',      'Non');

# to be found in web page
my ($quiz1_id, $quiz2_id, $quiz3_id, $quiz4_id);
my $quiz3_link;
my ($item1_id, $item2_id, $item3_id, $item4_id, $item5_id, $item6_id);
my $input_id;
my ($dernier_score1, $dernier_score2);

# get a CSRF token from a page
sub csrf {
  return (csrf_token => $t->ua->get(shift)->res->dom->at('form input[name=csrf_token]')->val);
}
ok(csrf($login_form), 'got a CSRF token from a page');

# to extract an item_id from the author page, call it just after adding a new item
sub item_id {
  my $question = shift;
  my $input_id = $t->tx->res->dom->at("input[name=updated_question][value=$question]")->attr('id');
  $input_id =~ /question-item-id-(.*)/;
  return $1;
}

# Register users for testing, no email
$t->post_ok($register_page => form => {csrf($register_form), name => $name, pwd1 => $pwd, pwd2 => $pwd})
  ->status_is(200)
  ->text_like('b#notif-ok' => qr/You are now registered./);
$t->get_ok($logout_page)->status_is(200);

$t->post_ok($register_page => form => {csrf($register_form), name => $name2, pwd1 => $pwd2, pwd2 => $pwd2})
  ->status_is(200)
  ->text_like('b#notif-ok' => qr/You are now registered./);
$t->get_ok($logout_page)->status_is(200);


subtest 'Prepare the quizzes' => sub {

  # First private quiz for a user

  $t->post_ok($login_page => form => {csrf($login_form), name => $name, pwd => $pwd})
    ->status_is(200)
    ->text_like('b' => qr/Login successful/);

  $t->post_ok($add_quiz_page => form => {csrf($author_page), new_quiz_name => $quiz1_name})
    ->status_is(200)
    ->text_like('b#notif-ok' => qr/Quiz created/)
    ->text_is('h4' => $quiz1_name);

  $quiz1_id = $t->tx->res->dom->at('input[name=quiz_id]')->attr('value');

  $t->post_ok(
    $add_item_page => form => {
      csrf($author_page),
      new_question => $question1,
      new_answer   => $answer1,
      quiz_id      => $quiz1_id,
      quiz_name    => $quiz1_name
    }
    )
    ->status_is(200)
    ->text_like('b#notif-ok' => qr/Item created/)
    ->attr_is('input[name=updated_question]', 'value', $question1)
    ->attr_is('input[name=updated_answer]',   'value', $answer1);

  $item1_id = item_id($question1);

  # add a second question
  $t->post_ok(
    $add_item_page => form => {
      csrf($author_page),
      new_question => $question2,
      new_answer   => $answer2,
      quiz_id      => $quiz1_id,
      quiz_name    => $quiz1_name
    }
  )->status_is(200)->text_like('b#notif-ok' => qr/Item created/);

  $item2_id = item_id($question2);

  $t->get_ok($logout_page)->status_is(200);

  # Second private quiz for another user

  $t->post_ok($login_page => form => {csrf($login_form), name => $name2, pwd => $pwd2})
    ->status_is(200)
    ->text_like('b' => qr/Login successful/);

  $t->post_ok($add_quiz_page => form => {csrf($author_page), new_quiz_name => $quiz2_name})
    ->status_is(200)
    ->text_like('b#notif-ok' => qr/Quiz created/)
    ->text_is('h4' => $quiz2_name);

  $quiz2_id = $t->tx->res->dom->at("div#quiz-$quiz2_name input[name=quiz_id]")->attr('value');

  $t->post_ok(
    $add_item_page => form => {
      csrf($author_page),
      new_question => $question3,
      new_answer   => $answer3,
      quiz_id      => $quiz2_id,
      quiz_name    => $quiz2_name
    }
  )->status_is(200)->text_like('b#notif-ok' => qr/Item created/);

  $item3_id = item_id($question3);

  $t->post_ok(
    $add_item_page => form => {
      csrf($author_page),
      new_question => $question4,
      new_answer   => $answer4,
      quiz_id      => $quiz2_id,
      quiz_name    => $quiz2_name
    }
  )->status_is(200)->text_like('b#notif-ok' => qr/Item created/);

  $item4_id = item_id($question4);

  $t->get_ok($logout_page)->status_is(200);
};

subtest 'Grading a private quiz' => sub {

  $t->post_ok($login_page => form => {csrf($login_form), name => $name, pwd => $pwd})
    ->status_is(200)
    ->text_like('b' => qr/Login successful/);

  $t->get_ok($dashboard_page)
    ->status_is(200)
    ->text_is('p#single-question-asked span' => $question1, 'single is first question')
    ->text_like('p#single-question-asked' => qr/\(no answer yet\)/)
    ->text_is('div#do-quiz p#question-asked span' => $question1, 'do quiz is now first question')
    ->text_like('div#do-quiz p#question-asked' => qr/\(no answer yet\)/)
    ->text_like('form#do-quiz-select option'   => qr/$quiz1_name \(0%\)/, '0% grade on first question no answer');

  $t->get_ok($respond_page => form =>
      {csrf($respond_page), quiz_type => 'whole-quiz', item_id => $item1_id, response => $answer1})
    ->status_is(200)
    ->text_like('p#response-result' => qr/Good answer/);

  # first question of the first quiz must show as the single question
  $t->get_ok($dashboard_page)
    ->status_is(200)
    ->text_is('p#single-question-asked span' => $question2, 'single is now second question')
    ->text_like('p#single-question-asked' => qr/\(no answer yet\)/, 'second question stats')
    ->text_is('div#do-quiz p#question-asked span' => $question2, 'do quiz is now second question')
    ->text_like('div#do-quiz p#question-asked' => qr/\(no answer yet\)/,    'second question stats')
    ->text_like('form#do-quiz-select option'   => qr/$quiz1_name \(100%\)/, '100% grade after first good response');

  $t->get_ok($respond_page => form =>
      {csrf($respond_page), quiz_type => 'whole-quiz', item_id => $item2_id, response => $answer2})
    ->status_is(200)
    ->text_like('p#response-result' => qr/Good answer/);

  $t->get_ok($dashboard_page)
    ->status_is(200)
    ->text_is('p#single-question-asked span' => $question1, 'single is now first question')
    ->text_like('p#single-question-asked' => qr/your average score: 100%/)
    ->text_is('div#do-quiz p#question-asked span' => $question1, 'do quiz is now first question')
    ->text_like('div#do-quiz p#question-asked' => qr/your average score: 100%/)
    ->text_like('form#do-quiz-select option'   => qr/$quiz1_name \(100%\)/, '100% grade after first good response');

  $t->get_ok($respond_page => form =>
      {csrf($respond_page), quiz_type => 'whole-quiz', item_id => $item1_id, response => "x$answer1"})
    ->status_is(200)
    ->text_like('p#response-result' => qr/Wrong answer/);

  $t->get_ok($dashboard_page)
    ->status_is(200)
    ->text_is('p#single-question-asked span' => $question2, 'single is now second question')
    ->text_like('p#single-question-asked' => qr/\(your average score: 100%\)/, 'second question stats')
    ->text_is('div#do-quiz p#question-asked span' => $question2, 'do quiz is now second question')
    ->text_like('div#do-quiz p#question-asked' => qr/\(your average score: 100%\)/, 'second question stats')
    ->text_like('form#do-quiz-select option'   => qr/$quiz1_name \(67%\)/,          'one bad response out of three');

  $t->get_ok($respond_page => form =>
      {csrf($respond_page), quiz_type => 'single-question', item_id => $item2_id, response => $answer2})
    ->status_is(200)
    ->text_like('p#response-result' => qr/Good answer/);

  $t->get_ok($dashboard_page)
    ->status_is(200)
    ->text_is('p#single-question-asked span' => $question1, 'single is first question')
    ->text_like('p#single-question-asked' => qr/\(your average score: 50%\)/)
    ->text_is('div#do-quiz p#question-asked span' => $question1, 'do quiz is first question')
    ->text_like('div#do-quiz p#question-asked' => qr/\(your average score: 50%\)/)
    ->text_like('form#do-quiz-select option'   => qr/$quiz1_name \(75%\)/, 'one bad response out of four');

  # delete items to prevent confusions in subsequent tests with single question
  $t->post_ok($delete_item_page => form => {csrf($author_page), item_to_delete => $item1_id})
    ->status_is(200)
    ->text_like('b#notif-ok' => qr/Item deleted/);
  $t->post_ok($delete_item_page => form => {csrf($author_page), item_to_delete => $item2_id})
    ->status_is(200)
    ->text_like('b#notif-ok' => qr/Item deleted/);
  $t->post_ok($delete_quiz_page => form => {csrf($author_page), quiz_name_to_delete => $quiz1_name})
    ->status_is(200)
    ->text_like('b#notif-ok' => qr/Quiz deleted/);

  $t->get_ok($logout_page)->status_is(200);
};

subtest 'Grading another private quiz from another user' => sub {

  $t->post_ok($login_page => form => {csrf($login_form), name => $name2, pwd => $pwd2})
    ->status_is(200)
    ->text_like('b' => qr/Login successful/);

  $t->get_ok($dashboard_page)
    ->status_is(200)
    ->text_is('p#single-question-asked span' => $question3)
    ->text_like('p#single-question-asked' => qr/\(no answer yet\)/)
    ->text_is('div#do-quiz p#question-asked span' => $question3)
    ->text_like('div#do-quiz p#question-asked' => qr/\(no answer yet\)/)
    ->text_like('form#do-quiz-select option'   => qr/$quiz2_name \(0%\)/);

  # 3 wrong responses for question 3 and 1 good response
  $t->get_ok($respond_page => form =>
      {csrf($respond_page), quiz_type => 'single-question', item_id => $item3_id, response => $answer3})
    ->status_is(200)
    ->text_like('p#response-result' => qr/Good answer/);
  for (1 .. 3) {
    $t->get_ok($respond_page => form =>
        {csrf($respond_page), quiz_type => 'whole-quiz', item_id => $item3_id, response => "x$answer3"})
      ->status_is(200)
      ->text_like('p#response-result' => qr/Wrong answer/);
  }

  # 3 good responses for question 4 and 1 wrong response
  for (1 .. 3) {
    $t->get_ok($respond_page => form =>
        {csrf($respond_page), quiz_type => 'single-question', item_id => $item4_id, response => $answer4})
      ->status_is(200)
      ->text_like('p#response-result' => qr/Good answer/);
  }
  $t->get_ok($respond_page => form =>
      {csrf($respond_page), quiz_type => 'whole-quiz', item_id => $item4_id, response => "x$answer4"})
    ->status_is(200)
    ->text_like('p#response-result' => qr/Wrong answer/);

  $t->get_ok($dashboard_page)
    ->status_is(200)
    ->text_is('p#single-question-asked span' => $question3)
    ->text_like('p#single-question-asked' => qr/\(your average score: 25%\)/)
    ->text_is('div#do-quiz p#question-asked span' => $question3)
    ->text_like('div#do-quiz p#question-asked' => qr/\(your average score: 25%\)/)
    ->text_like('form#do-quiz-select option'   => qr/$quiz2_name \(50%\)/);

  # delete items to prevent confusions in subsequent tests with single question
  $t->post_ok($delete_item_page => form => {csrf($author_page), item_to_delete => $item3_id})
    ->status_is(200)
    ->text_like('b#notif-ok' => qr/Item deleted/);
  $t->post_ok($delete_item_page => form => {csrf($author_page), item_to_delete => $item4_id})
    ->status_is(200)
    ->text_like('b#notif-ok' => qr/Item deleted/);
  $t->post_ok($delete_quiz_page => form => {csrf($author_page), quiz_name_to_delete => $quiz2_name})
    ->status_is(200)
    ->text_like('b#notif-ok' => qr/Quiz deleted/);

  $t->get_ok($logout_page)->status_is(200);
};

subtest 'Concurrent users on a public quiz' => sub {

  # Create the public quiz

  $t->post_ok($login_page => form => {csrf($login_form), name => $name2, pwd => $pwd2})
    ->status_is(200)
    ->text_like('b' => qr/Login successful/);

  $t->post_ok($add_quiz_page => form => {csrf($author_page), new_quiz_name => $quiz3_name})
    ->status_is(200)
    ->text_like('b#notif-ok' => qr/Quiz created/)
    ->text_is('h4' => $quiz3_name);

  $quiz3_id   = $t->tx->res->dom->at('input[name=quiz_id]')->attr('value');
  $quiz3_link = $t->tx->res->dom->at("p#link_do_quiz_$quiz3_id a")->attr('href');
  like($quiz3_link => qr!quizs/\w+!, 'got the direct link to quiz');

  $t->post_ok(
    $add_item_page => form => {
      csrf($author_page),
      new_question => $question5,
      new_answer   => $answer5,
      quiz_id      => $quiz3_id,
      quiz_name    => $quiz3_name
    }
  )->status_is(200)->text_like('b#notif-ok' => qr/Item created/);
  $item5_id = item_id($question5);

  # add a second question
  $t->post_ok(
    $add_item_page => form => {
      csrf($author_page),
      new_question => $question6,
      new_answer   => $answer6,
      quiz_id      => $quiz3_id,
      quiz_name    => $quiz3_name
    }
  )->status_is(200)->text_like('b#notif-ok' => qr/Item created/);
  $item6_id = item_id($question6);

  $t->post_ok($update_quiz_page => form => {csrf($author_page), quiz_id => $quiz3_id, visible => 'public'})
    ->status_is(200)
    ->text_like('b#notif-ok' => qr/Quiz updated/);

  $t->get_ok($quiz3_link)
    ->status_is(200)
    ->text_is('p#question-asked span#question' => $question5)
    ->text_like('p#question-asked' => qr/\(no answer yet\)/)
    ->element_exists_not('p#quiz-score');

  # 3 good responses for question 5 and 1 wrong response
  for (1 .. 3) {
    $t->get_ok($respond_page => form =>
        {csrf($respond_page), quiz_type => 'whole-quiz', item_id => $item5_id, response => $answer5})
      ->status_is(200)
      ->text_like('p#response-result' => qr/Good answer/);
  }
  $t->get_ok($respond_page => form =>
      {csrf($respond_page), quiz_type => 'whole-quiz', item_id => $item5_id, response => "x$answer5"})
    ->status_is(200)
    ->text_like('p#response-result' => qr/Wrong answer/);

  # 1 good response for question 6
  $t->get_ok($respond_page => form =>
      {csrf($respond_page), quiz_type => 'whole-quiz', item_id => $item6_id, response => $answer6})
    ->status_is(200)
    ->text_like('p#response-result' => qr/Good answer/);

  $dernier_score2 = 80;

  $t->get_ok($quiz3_link)
    ->status_is(200)
    ->text_is('p#question-asked span#question' => $question6, 'question 6 has less responses for this user')
    ->text_like('p#question-asked' => qr/\(your average score: 100%\)/)
    ->text_like('p#quiz-score'     => qr/score for this quiz: $dernier_score2%/);

  $t->get_ok($dashboard_page)
    ->status_is(200)
    ->text_is('p#single-question-asked span' => $question6)
    ->text_like('p#single-question-asked' => qr/\(your average score: 100%\)/)
    ->text_is('div#do-quiz p#question-asked span' => $question6)
    ->text_like('div#do-quiz p#question-asked' => qr/\(your average score: 100%\)/)
    ->text_like('form#do-quiz-select option'   => qr/$quiz3_name \($dernier_score2%\)/);

  $t->get_ok($logout_page)->status_is(200);

  # log out and log in again, no change

  $t->post_ok($login_page => form => {csrf($login_form), name => $name2, pwd => $pwd2})
    ->status_is(200)
    ->text_like('b' => qr/Login successful/);

  $t->get_ok($quiz3_link)
    ->status_is(200)
    ->text_is('p#question-asked span#question' => $question6, 'question 6 has less responses for this user')
    ->text_like('p#question-asked' => qr/\(your average score: 100%\)/)
    ->text_like('p#quiz-score'     => qr/score for this quiz: $dernier_score2%/);

  $t->get_ok($dashboard_page)
    ->status_is(200)
    ->text_is('p#single-question-asked span' => $question6)
    ->text_like('p#single-question-asked' => qr/\(your average score: 100%\)/)
    ->text_is('div#do-quiz p#question-asked span' => $question6)
    ->text_like('div#do-quiz p#question-asked' => qr/\(your average score: 100%\)/)
    ->text_like('form#do-quiz-select option'   => qr/$quiz3_name \($dernier_score2%\)/);

  $t->get_ok($logout_page)->status_is(200);


  # connect as another user and do the same public quiz

  $t->post_ok($login_page => form => {csrf($login_form), name => $name, pwd => $pwd})
    ->status_is(200)
    ->text_like('b' => qr/Login successful/);

  $t->get_ok($quiz3_link)
    ->status_is(200)
    ->text_like('p#question-asked' => qr/\(no answer yet\)/, 'no confusion with other users responses')
    ->text_is('p#question-asked span#question' => $question5, 'first question of the quiz')
    ->element_exists_not('p#quiz-score');

  # 1 good responses for question 5
  $t->get_ok($respond_page => form =>
      {csrf($respond_page), quiz_type => 'whole-quiz', item_id => $item5_id, response => $answer5})
    ->status_is(200)
    ->text_like('p#response-result' => qr/Good answer/);

  # 3 wrong responses for question 6
  for (1 .. 3) {
    $t->get_ok($respond_page => form =>
        {csrf($respond_page), quiz_type => 'whole-quiz', item_id => $item6_id, response => "x$answer6"})
      ->status_is(200)
      ->text_like('p#response-result' => qr/Wrong answer/);
  }

  $dernier_score1 = 25;

  $t->get_ok($quiz3_link)
    ->status_is(200)
    ->text_is('p#question-asked span#question' => $question5, 'question 5 has less responses for this user')
    ->text_like('p#question-asked' => qr/\(your average score: 100%\)/)
    ->text_like('p#quiz-score'     => qr/score for this quiz: $dernier_score1%/);

  # NOTE the Dashboard does not include questions from public quizzes so this user should have nothing in the dashboard

  $t->get_ok($logout_page)->status_is(200);


  # connect as the previous user, nothing has changed

  $t->post_ok($login_page => form => {csrf($login_form), name => $name2, pwd => $pwd2})
    ->status_is(200)
    ->text_like('b' => qr/Login successful/);

  $t->get_ok($quiz3_link)
    ->status_is(200)
    ->text_is('p#question-asked span#question' => $question6, 'question 6 has less responses for this user')
    ->text_like('p#question-asked' => qr/\(your average score: 100%\)/)
    ->text_like('p#quiz-score'     => qr/score for this quiz: $dernier_score2%/);

  $t->get_ok($dashboard_page)
    ->status_is(200)
    ->text_is('p#single-question-asked span' => $question6)
    ->text_like('p#single-question-asked' => qr/\(your average score: 100%\)/)
    ->text_is('div#do-quiz p#question-asked span' => $question6)
    ->text_like('div#do-quiz p#question-asked' => qr/\(your average score: 100%\)/)
    ->text_like('form#do-quiz-select option'   => qr/$quiz3_name \($dernier_score2%\)/);

  $t->get_ok($logout_page)->status_is(200);

# TODO try with a non logged in user
};


# delete the temporary test schema
$t->app->pg->migrations->migrate(0);

done_testing();
