// Borrows preprepped code from different 'toolboxes'
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

//defines that wherever the 'nickname' is used this is the size
#define MAX_TICKETS 100 // maximum amount of tickets
#define MAX_LINE 512 // the longest input line read in one go
#define NUM_FIELDS 5 // each line should have 5 pieces
#define TEXT_SIZE 64 // each teaxt box holds 63 characters, plus invisble marker '\0'

//2. The ticket card
// design a new data type made up of several items grouped together
typedef struct
{
    char client[TEXT_SIZE]; // a box for the clients name
    int id; // a whole number for the ticket ID
    char title[TEXT_SIZE]; // a box for the title
    char priority[TEXT_SIZE]; // a box for high, medium or low
    char status[TEXT_SIZE]; // a box for open or closed
} ticket; // form ends here and is named ticket

//3.Turning words into ranks
// a function that takes a priority and returns a number
// static means its only used in this file // FIND OUT WHY
// const means it will not change the word
// * means it recieves the address of the text
static int priority_rank(const char *priority)
{ // lower numbers first
    //string compare gives 0 when 2 texts match, high gets rank 0
    if (strcmp(priority, "high") == 0) return 0;
    // medium comes second
    if (strcmp(priority, "medium") == 0) return 1;
    // low comes third
    if (strcmp(priority, "low") == 0) return 2;
    // anything unexpected goes to the back of the queue
    return 3;
}


static int status_rank(const char *status)
{
    if (strcmp(status, "open") == 0) return 0;
    if (strcmp(status, "closed") == 0) return 1;
    return 2;
}

// FIND OUT MORE ABOUT THIS SECTION
//4. Deciding whether two cards are in the wrong order
//Look at the card a (front) card b(behind) Answer 1(yes, swap) or 0(no)
static int should_swap(const ticket *a, const ticket *b, const char *sort_by)
{//start
    //are we sorting by client
    if (strcmp(sort_by, "client") == 0)
    {// start if we are
        //swap if a's name comes after bs
        return strcmp(a->client, b->client) > 0;
    }
    //sorting by status
    if (strcmp(sort_by, "status") == 0)
    {//swap if a has a later status than b
        return status_rank(a->status) > status_rank(b->status);
    }
    //sorting by ID?
    if (strcmp(sort_by, "id") == 0)
    {//swap if a's id number is bigger
        return a->id > b->id;
    }
    // Default: sort by priority (high -> medium -> low)
    //Otherwise swap if a is less urgent than b
    return priority_rank(a->priority) > priority_rank(b->priority);
}

// WHY DO WE USE THIS
// 5. Cutting a line into pieces
//cut a line at each | and record where every piece starts
static int split_fields(char *line, char *fields[], int max_fields)
{
    int count = 0; //no pieces found yet
    char *p = line; // p is a pointer resting at the start of the line
    while (count < max_fields) // repeat while there is room for more pieces
    {
        fields[count++] = p; // Note where this piece starts, then add 1 to count
        char *bar = strchr(p, '|'); //find the next bar from the pointer
        if (bar == NULL) break; // no pipe was found so stop
        *bar = '\0';// replace the pipe with an end marker
        p = bar + 1;//move the pointer to just after the cut
    }
    return count; //report how many pieces were found
}


// the program starts here .argc counts the words and argv holds them
int main(int argc, char *argv[])
{
    //CHECK THIS LINE
    const char *sort_by = (argc > 1) ? argv[1] : "priority";

    //a tray with the space of 100 cards
    ticket tickets[MAX_TICKETS];
    //cards filled so far
    int count = 0;
    //a notepad for the line being read
    char line[MAX_LINE];
    //Which line we are on, for error messages
    int line_number = 0;
//read one line at a time from standard input until nothing is left
    while (fgets(line, sizeof(line), stdin) != NULL)
    {
        //add one to the line number
        line_number++;
        //trim off the Enter characters at the end of the line
        line[strcspn(line, "\r\n")] = '\0';
        //if the line is empty, skip to the next one
        if (line[0] == '\0') continue;
//checks if the tray is full
        if (count >= MAX_TICKETS)
        {
            //prints an error that that there are too many tickets
            fprintf(stderr, "Too many tickets (the limit is %d)\n", MAX_TICKETS);
            break; //stop reading
        }
//five fingers, one for each piece
        char *fields[NUM_FIELDS];
        //cut the line - Did we get fewer than 5 pieces
        if (split_fields(line, fields, NUM_FIELDS) != NUM_FIELDS)
        {//explain which line was bad
            fprintf(stderr, "Line %d skipped: expected %d fields\n", line_number, NUM_FIELDS);
            continue; //skip it
        }

        char *end;//will mark where the number reading stopped
        long id = strtol(fields[1], &end, 10);//CHECK THIS FOR BETTER EXPLANATION
        if (end == fields[1] || *end != '\0')//CHECK THIS ASWELL
        {
            fprintf(stderr, "Line %d skipped: ticket id is not a number\n", line_number);
            continue;
        }

        ticket *t = &tickets[count];
        /
        snprintf(t->client, TEXT_SIZE, "%s", fields[0]);
        t->id = (int) id;
        snprintf(t->title, TEXT_SIZE, "%s", fields[2]);
        snprintf(t->priority, TEXT_SIZE, "%s", fields[3]);
        snprintf(t->status, TEXT_SIZE, "%s", fields[4]);
        count++;
    }

//7. Sorting(bubble sort)
//each pass moves one more card into its final place
    for (int i = 0; i < count - 1; i++)
    {//walking along neighbouring pairs, ignoring the end part already sorted
        for (int j = 0; j < count - i - 1; j++)
        {//are these two neighbours in the wrong order?
            if (should_swap(&tickets[j], &tickets[j + 1], sort_by))
            {//put the first card aside
                ticket temp = tickets[j];
                //move the second card to the first card
                tickets[j] = tickets[j + 1];
                //put the set-aside card behind it
                tickets[j + 1] = temp;
            }
        }
    }

    //8. Counting how many of each are open
    //six tally counters starting at 0
    int open = 0, closed = 0, high = 0, medium = 0, low = 0, open_high = 0;
    for (int i = 0; i < count; i++)
    {//if the ticket is open 1, closed 0
        int is_open = strcmp(tickets[i].status, "open") == 0;
        //get a priority number
        int rank = priority_rank(tickets[i].priority);

        //Add to open, or else closed
        if (is_open) open++; else closed++;
        //tally how many high
        if (rank == 0) high++;
        //or medium
        else if (rank == 1) medium++;
        //or low
        else if (rank == 2) low++;
        //open and high means needs attention
        if (is_open && rank == 0) open_high++;
    }
//9. Printing the report
    printf("Sorted by: %s\n", sort_by);
    printf("%-22s %3s  %-26s %-9s %s\n", "CLIENT", "ID", "TITLE", "PRIORITY", "STATUS");
    printf("-----------------------------------------------------------------------\n");
    for (int i = 0; i < count; i++)
    {
        printf("%-22s %3d  %-26s %-9s %s\n", tickets[i].client, tickets[i].id,
               tickets[i].title, tickets[i].priority, tickets[i].status);
    }

    printf("\n");
    printf("Total tickets: %d   Open: %d   Closed: %d\n", count, open, closed);
    printf("High: %d   Medium: %d   Low: %d\n", high, medium, low);
    printf("Open high-priority tickets needing attention: %d\n", open_high);

    return 0;
}
