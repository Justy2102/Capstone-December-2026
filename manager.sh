#!/usr/bin/env bash
set -e # stop script of a command fails

# Move into the folder where this script lives
# $0 is an automatically assigned name or pth of the script itself
# exit 1 means that if moving into the file fails, quit with an error
cd "$(dirname "$0")" || exit 1


# for item in the list of 5 items go through each one and check if if it exists or not
for f in tickets.sql report.sql report backup.sh restore.sh; do
    if [ ! -e "$f" ]; then
        echo "Missing required file: $f"
        exit 1
    fi
done

# Gives files permission to run
chmod +x backup.sh restore.sh report 2>/dev/null

# if the database does not exist yet
if [ ! -f tickets.db ]; then
    # tells the user the database is being created
    echo "Initializing tickets.db from tickets.sql..."
    # Create the database by feeding it the instructions in tickets.sql
    # the '<' means take input from this file
    sqlite3 tickets.db < tickets.sql
fi

# Start a function called add_entry, Nothing runs until menu calls it
add_entry() {
    echo #! Prints an empty line
    # Prints a heading
    echo "=== Add New Ticket ==="
    # Show every client's ID and name , sorted by ID
    sqlite3 -header -column tickets.db "SELECT id, name FROM clients ORDER BY id;"
    echo #! Prints an empty line

    # Keeps running until the answer is acceptable
    while true; do
        #! -p (shows a question) -r (keep in exactly the way its typed) and store and stores answer in client_id
        read -r -p "Enter Client ID: " client_id
        if [[ "$client_id" =~ ^[0-9]+$ ]]; then
            exists=$(sqlite3 -list -noheader tickets.db "SELECT COUNT(*) FROM clients WHERE id = $client_id;")
            [ "$exists" -eq 1 ] && break
        fi
        echo "Invalid Client ID. Pick an ID from the table above."
    done

# Second loop asking for the title
    while true; do
    # asks for the title to be entered
        read -r -p "Enter Ticket Title: " title
        # if something was typed move on
        [ -n "$title" ] && break
        # if there is no input, echo error
        echo "Title cannot be empty."
    done

# a while loop for priority
    while true; do
    # Asks for the priority
        read -r -p "Enter Priority (high / medium / low): " priority
        # Turn the answer into lowercase - for uniformity
        priority="${priority,,}"
        # if the answer is high or medium or low move on
        [[ "$priority" == "high" || "$priority" == "medium" || "$priority" == "low" ]] && break
        # Any other answer , explain what is allowed
        echo "Please type high, medium, or low."
    done

#Loop for the Status
    while true; do
    # Asks for the status
        read -r -p "Enter Status (open / closed) [default: open]: " status
        # if the user pressed enter, means open as default if empty
        status="${status:-open}"
        # Make it lowercase
        status="${status,,}"
        # Accept only open or closed
        [[ "$status" == "open" || "$status" == "closed" ]] && break
        #Error if not open or close
        echo "Please type open or closed."
    done

# Double the apostrophe in the title
    safe_title="${title//\'/\'\'}"
    # Save the new ticket to database / Pragma - tells SQLite to enforce links between tables if the tables declare them,
    # so that a ticket cannot point to a missing client
    sqlite3 tickets.db "PRAGMA foreign_keys = ON; INSERT INTO tickets (client_id, title, priority, status) VALUES ($client_id, '$safe_title', '$priority', '$status');"
    # Prints a success message
    printf "Ticket added successfully!"
}

# Start the function close ticket
close_ticket() {
    echo
    echo "=== Close an Open Ticket ==="
    # Count the open tickets and remember the number to make sure there re tickets to open
    open_count=$(sqlite3 -list -noheader tickets.db "SELECT COUNT(*) FROM tickets WHERE status = 'open';")
    # if there are none then say so
    if [ "$open_count" -eq 0 ]; then
        echo "There are currently no open tickets."
        return #Leave the function and go back to menu
    fi

# list the open tickets t and c are nicknames for the two tables t = tickets , c = clients;
    sqlite3 -header -column tickets.db "SELECT t.id, c.name AS client, t.title, t.priority, t.status FROM tickets t JOIN clients c ON t.client_id = c.id WHERE t.status = 'open' ORDER BY t.id;"
    echo # print an empty line

# Keep asking until the ID is valid
    while true; do
    #ask which ticket to close
        read -r -p "Enter Open Ticket ID to close (or 0 to cancel): " ticket_id
        #CHeck that its digits only
        if [[ "$ticket_id" =~ ^[0-9]+$ ]]; then
        #if it is 0, print Cancelled and go back to menu
            [ "$ticket_id" -eq 0 ] && echo "Cancelled." && return
            #Check that an OPEN ticket with this ID exists
            exists=$(sqlite3 -list -noheader tickets.db "SELECT COUNT(*) FROM tickets WHERE id = $ticket_id AND status = 'open';")
            #if it does, leave the loop
            [ "$exists" -eq 1 ] && break
        fi
        #Otherwise explain and repeat loop
        echo "Invalid ID. Pick an open Ticket ID from the list above."
    done

# Change that tickets status to closed
    sqlite3 tickets.db "UPDATE tickets SET status = 'closed' WHERE id = $ticket_id;"
    # Print a confirmation %s is a blank space that gets filled with the ticket ID
    printf "Ticket #%s marked as closed!" "$ticket_id"
}

# Start the report function
view_report() {
    echo
    echo "=== Report Options ==="
    #show choice 1
    echo "1) Full report"
    #show choice 2
    echo "2) Custom SQL query"
    #store the choice in variable mode
    read -r -p "Choose report mode [1-2]: " mode

#do this if choice is 2
    if [ "$mode" = "2" ]; then
        echo
        #shows the user what tables and columns exist
        echo "Tables: clients (id, name), tickets (id, client_id, title, priority, status)"
        #Shows a sample query, it is only printed not run
        echo "Example: SELECT c.name, t.id, t.title, t.priority, t.status FROM clients c JOIN tickets t ON t.client_id = c.id WHERE t.status = 'open';"
        #ask the user to type their own sql and saves it in variable custom_sql
        read -r -p "Enter SQL query: " custom_sql
        # variable is empty print Query cancelled and go back to menu
        if [ -z "$custom_sql" ]; then
            echo "Query cancelled."
            return
        fi
        echo
        #Run the typed query. '||' if it fails show a friendly message
        sqlite3 -header -column tickets.db "$custom_sql" || echo "SQL error: check your query syntax."
        return # finished, so skip full report
    fi

    echo
    echo "=== Sort Report By ==="
    echo "1) Priority (high -> medium -> low) [default]"
    echo "2) Client Name (A -> Z)"
    echo "3) Status (open -> closed)"
    echo "4) Ticket ID (1 -> N)"
    #store the choice
    read -r -p "Choose sort order [1-4]: " sort_choice

#multiple choice, compare the answer with each option
    case "$sort_choice" in
        2) sort_by="client" ;;
        3) sort_by="status" ;;
        4) sort_by="id" ;;
        *) sort_by="priority" ;;
    esac #end of case

    echo
    # an assembly line , tells the report program how to sort the rows // CHECK FOR BETTER EXPLANATION
    sqlite3 -list -noheader -separator '|' tickets.db < report.sql | ./report "$sort_by"
}

#start remove entry function
remove_entry() {
    echo
    echo "=== Remove Ticket ==="
    #lists all tickets with client names
    sqlite3 -header -column tickets.db "SELECT t.id, c.name AS client, t.title, t.priority, t.status FROM tickets t JOIN clients c ON t.client_id = c.id ORDER BY t.id;"
    echo

#keep asking until valid
    while true; do
    #asks which ticket to delete
        read -r -p "Enter Ticket ID to remove (or 0 to cancel): " ticket_id
        if [[ "$ticket_id" =~ ^[0-9]+$ ]]; then #checks if its digits only
            # 0 cancels
            [ "$ticket_id" -eq 0 ] && echo "Cancelled." && return
            # CHeck that the ticket exists
            exists=$(sqlite3 -list -noheader tickets.db "SELECT COUNT(*) FROM tickets WHERE id = $ticket_id;")
            #if it does leave the loop
            [ "$exists" -eq 1 ] && break
        fi
        echo "Invalid Ticket ID. Choose an ID from the list above."
    done

# Asks to make sure you want to delete captial means default
    read -r -p "Are you sure you want to delete ticket #$ticket_id? (y/N): " confirm
#only a y or Y counts as yes (,, changes it to lowercase)
    if [[ "${confirm,,}" == "y" ]]; then
    #Delete that one ticket and turns off link-checking for this command
        sqlite3 tickets.db "DELETE FROM tickets WHERE id = $ticket_id;"
#Confirm deletion
        printf "Ticket #%s removed." "$ticket_id"
    else #if no print this..
        echo "Deletion cancelled."
    fi
}

#start the backup function
backup_entries() {
    echo
    echo "=== Backup Database & Report ==="
    #Run the backup script in this folder
    ./backup.sh
}

#start the function that shows the latest report
view_latest_backup_report() {
    echo
    #lists saved reports newest first(ls -t),
    #keep only the tope one and store its name * matches any character
    #Errors are hidden //CHECK WHY
    LATEST_REPORT=$(ls -t backups/report_*.txt 2>/dev/null | head -n 1)
    #if a report was found show its name
    if [ -n "$LATEST_REPORT" ]; then
        echo "=== Latest Saved Report ($LATEST_REPORT) ==="
        #Print the files contents
        cat "$LATEST_REPORT"
    else
        echo "No saved reports found yet. Choose Option 5 first."
    fi
}

#start the restore function
restore_entries() {
    echo
    echo "=== Restore Latest Backup ==="
    #run the restore script, which does the actual restoring
    ./restore.sh
}

while true; do
    echo
    echo
    printf "==========================================\n"
    printf "  IT Support Ticket Management System     \n"
    printf "==========================================\n"
    echo "1) Make a new entry (Add Ticket)"
    echo "2) Close an open ticket"
    echo "3) Get a report (Full or Custom SQL)"
    echo "4) Remove an entry (Delete Ticket)"
    echo "5) Backup entries & report"
    echo "6) View latest saved report"
    echo "7) Restore latest backup"
    echo "8) Exit"
    echo
    #wait for the user's choice and store it in the variable
    read -r -p "Choose an option [1-8]: " choice

    case "$choice" in
    #runs add_entry function
        1) add_entry ;;
        #runs close_ticket function
        2) close_ticket ;;
        #runs view_report function
        3) view_report ;;
        #runs remove_entry function
        4) remove_entry ;;
        #runs backup_entries function
        5) backup_entries ;;
        #runs lates backup report function
        6) view_latest_backup_report ;;
        #runs restore_entries function
        7) restore_entries ;;
        #says goodbye and ends the script, the ';' seperates the 2 commands
        8) echo "Goodbye!"; exit 0 ;;
        #anything else gets an error
        *) echo "Invalid option. Please enter 1 to 8." ;;
    esac
done #go back to the top of the loop and show the menu again
