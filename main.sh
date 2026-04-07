#!/usr/bin/bash
#!/usr/bin/env bash

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DATABASES_DIR="$ROOT_DIR/Databases"
mkdir -p "$DATABASES_DIR"

# ----------------------------------------------------------------------------- menu
menu() {
    echo
    echo "DBMS with Bash."
    sleep 1
    echo "Welcome to main menu."
    echo
    echo "Please enter your choice:"
    echo "  1) Create Database"
    echo "  2) List Database"
    echo "  3) Connect To Database"
    echo "  4) Drop Database"
    echo "  0) Exit"
    echo -n ": "
    read -r replay
    case "$replay" in
        1) create_database_flow ;;
        2) list_databases_flow ;;
        3) connect_database ;;
        4) drop_database_flow ;;
        0) exit 0 ;;
        *) echo "Invalid choice."; sleep 1; menu ;;
    esac
}

# ----------------------------------------------------------------------------- DB: create
create_database() {
    read -rp "Enter your database name: " dbName
    regex='^[A-Za-z]+$'
    local dbFile="$DATABASES_DIR/$dbName"
    if [[ -f "$dbFile" ]]; then
        echo "Can't create database $dbName: a file with that name exists."
        sleep 1
        menu
        return
    fi
    if [[ -d "$dbFile" ]]; then
        echo "Can't create database $dbName: database exists."
        echo "You can connect with it or drop it. Back to menu."
        sleep 1
        menu
        return
    fi
    if [[ "$dbName" =~ $regex ]]; then
        mkdir -p "$dbFile" 2>/dev/null
        echo "Database "$dbName" Created Succesfully."
    else
        echo "Your database name must be letters only (e.g. myDB, Database)."
        create_database
    fi
}

create_database_flow() {
    create_database
    read -rp "Go back to main menu [Y/y, N/n for exit]: " choice_r
    case "$choice_r" in
        [Yy]) menu ;;
        [Nn]) return ;;
        *) echo "Y/y or N/n only." ;;
    esac
}

# ----------------------------------------------------------------------------- DB: list
list_databases_flow() {
    declare -a lists=()
    if [[ -d "$DATABASES_DIR" ]]; then
        for dir in "$DATABASES_DIR"/*/; do
            [[ -e "$dir" ]] || continue
            dir=${dir%/}
            lists+=("${dir##*/}")
        done
    fi

    if [[ ${#lists[@]} -eq 0 ]]; then
        echo
        echo "There are no databases yet. Do you want to create one?"
        select answer in 'yes' 'no'; do
            case "$answer" in
                [Yy])
                    create_database
                    menu
                    ;;
                [Nn])
                    echo "Back to menu."
                    sleep 1
                    menu
                    ;;
                *) echo "Please answer with Y/y or N/n." ;;
            esac
            break
        done
    else
        echo
        echo "=== Available Databases ==="
        printf '%s\n' "${lists[@]}"
        echo "==========================="
    fi

    read -rp "Go back to main menu [Y/y, N/n for exit]: " choice
    case "$choice" in
        [Yy]) menu ;;
        [Nn]) return ;;
        *) echo "Please enter Y/y or N/n only."; menu ;;
    esac
}

# ----------------------------------------------------------------------------- DB: drop
drop_database_flow() {
    read -rp "Enter your database name: " dropdb
    if [[ -z "$dropdb" ]]; then
        echo "No database name entered."
    elif rm -rf "${DATABASES_DIR}/${dropdb}" 2>/dev/null; then
        echo "Database dropped."
    else
        echo "Database does not exist or could not be removed."
    fi
    read -rp "Go back to main menu [Y/y, N/n for exit]: " choice_d
    case "$choice_d" in
        [Yy]) menu ;;
        [Nn]) return ;;
        *) echo "Please enter Y/y or N/n only." ;;
    esac
}

# ----------------------------------------------------------------------------- DB: connect + table menu
connect_database() {
    read -rp "Please enter your database name: " connect_dbname
    local db_path="${DATABASES_DIR}/${connect_dbname}"

    if [[ ! -d "$db_path" ]]; then
        echo "Database doesn't exist."
        return 1
    fi

    cd "$db_path" || {
        echo "Failed to open database."
        return 1
    }

    local current_db
    current_db="$(basename "$db_path")"

    while true; do
        PS3=$'\nCurrent database: '"$current_db"$'\nPlease enter your choice: '
        select option in \
            "Create table" \
            "List tables" \
            "Insert into table" \
            "Delete table" \
            "Select from table" \
            "Update tables" \
            "Delete from table" \
            "Back to menu" \
            "Exit"
        do
            case "$option" in
                "Create table") create_table ;; 
                "List tables") list_tables ;;
                "Insert into table") insert_into_table ;;
                "Delete table") delete_table_files ;;
                "Select from table") select_from_table ;;
                "Update tables") update_table_rows ;;
                "Delete from table") delete_from_table_rows ;;
                "Back to menu")
                    cd "$ROOT_DIR" || true
                    menu
                    return 0
                    ;;
                "Exit") exit 0 ;;
                *) echo "Invalid option. Please try again." ;;
            esac
            break
        done
    done
}

# ----------------------------------------------------------------------------- table: create (from createTable.sh)
create_table() {
    declare -a list
    local regexNum='0-9'
    local regex='A-Za-z'
    local pkAssigned=false

    colName() {
        read -rp "Enter column name: " colName
        if [[ ! "$colName" =~ ^[$regex]+$ ]]; then
            echo "Column should have characters [A-Za-z] only."
            rm -f "$tableName" "$tableName.attr"
            return 1
        fi
        list=("${list[@]}" "$colName")
    }

    colType() {
        read -rp "Column type [int/i, varchar/v]: " columnType
        case "$columnType" in
            int|i) list=("${list[@]}:int") ;;
            varchar|v) list=("${list[@]}:varchar") ;;
            *)
                echo "Error [must be int or varchar]"
                rm -f "$tableName" "$tableName.attr"
                return 1
                ;;
        esac
    }

    colPK() {
        if $pkAssigned; then
            colType
            return
        fi
        read -rp "Is this column a primary key? [Y/y or N/n]: " PK
        case "$PK" in
            [Yy])
                colType
                list=("${list[@]}:PK")
                pkAssigned=true
                ;;
            [Nn]) colType ;;
            *)
                echo "Error [must be Y/y or N/n]"
                rm -f "$tableName" "$tableName.attr"
                return 1
                ;;
        esac
    }

    read -rp "Enter your table name: " tableName
    if [[ ! "$tableName" =~ ^[$regex]+$ ]]; then
        echo "Error: table name must have letters only."
    elif [[ -e "$tableName" ]]; then
        echo "Table already exists. Back to connected DB menu."
    else
        read -rp "Enter number of columns: " colNum
        if [[ ! "$colNum" =~ ^[$regexNum]+$ ]]; then
            echo "Column count must be a number only."
        else
            touch "$tableName" "$tableName.attr"
            local i=0
            while ((i < colNum)); do
                echo "---------------Column $((i + 1))-----------------"
                colName || return 1
                colPK || return 1
                i=$((i + 1))
            done
                echo "---------------------------------------------"
            echo "${list[@]}" | tr ' ' '\n' >"$tableName.attr"
            echo "Table $tableName created successfully."
        fi
    fi
}

# ----------------------------------------------------------------------------- table: list
list_tables() {
    echo
    echo "----------Tables-------------"
    ls | grep -v '\.attr$' || true
    echo "-----------------------------"
    echo
}

# ----------------------------------------------------------------------------- table: insert
insert_into_table() {
    local regex='A-Za-z'
    local regexNum='0-9'

    add_record() {
        local colNum
        colNum=$(awk 'END{print NR}' "$tName.attr")
        local i=1
        while ((i <= colNum)); do
            local checkColname checkColType checkColPK
            checkColname=$(awk 'BEGIN {FS=":"}{if (NR=='"$i"') print $1}' "$tName.attr")
            checkColType=$(awk 'BEGIN {FS=":"}{if (NR=='"$i"') print $2}' "$tName.attr")
            checkColPK=$(awk 'BEGIN {FS=":"}{if (NR=='"$i"') print $3}' "$tName.attr")
            read -rp "Enter your record $checkColname:" record_
            if [[ "$checkColType" == 'int' ]]; then
                while [[ ! "$record_" =~ ^[$regexNum]+$ ]]; do
                    echo "ERR [you must enter numbers only]"
                    echo "Enter your record again"
                    read -r record_
                done
            elif [[ "$checkColType" == 'varchar' ]]; then
                while [[ ! "$record_" =~ ^[$regex]+$ ]]; do
                    echo "ERR [you must enter english characters only]"
                    echo "Enter your record again"
                    read -r record_
                done
            fi
            if [[ "$checkColPK" == 'PK' ]]; then
                local val
                val=$(awk -v var="$i" -F ':' 'BEGIN{ORS=" "} {print $var}' "$tName")
                for item in $val; do
                    if [[ "$item" == "$record_" ]]; then
                        echo "ERR [primary key must be unique]"
                        return 1
                    fi
                done
            fi
            if ((i < colNum)); then
                record+="$record_:"
            else
                record+="$record_"
            fi
            i=$((i + 1))
        done
        echo -n "${record}" >>"$tName"
        echo >>"$tName"
    }

    read -rp "Enter table name:" tName
    if [[ -e "$tName" ]]; then
        declare -a record=""
        add_record
    else
        echo "Table doesn't exist."
    fi
}

# ----------------------------------------------------------------------------- table: drop files
delete_table_files() {
    echo "Enter table name:"
    read -r deletedTable
    if [[ -e "$deletedTable" ]]; then
        rm -f "$deletedTable" "$deletedTable.attr"
        echo "Table deleted."
    else
        echo "File does not exist."
    fi
}

# ----------------------------------------------------------------------------- table: select
select_from_table() {
    local tName option
    selectAll() {
        echo
        local line
        line=$(awk -F: 'BEGIN { ORS=":" }; { print $1 }' "$tName.attr")
        echo "$line"
        cat "$tName"
        echo
    }

    selectById() {
        echo "Enter your line number:"
        read -r number_
        if [[ ! "$number_" =~ ^[0-9]+$ ]]; then
            echo "error"
        else
            echo
            local line
            line=$(awk -F: 'BEGIN { ORS=":" }; { print $1 }' "$tName.attr")
            echo "$line"
            sed -n "${number_}p" "$tName"
            echo
        fi
    }

    selectFromTo() {
        echo "Enter your start line number:"
        read -r numStart
        echo "Enter your end line number:"
        read -r numEnd
        if [[ ! "$numStart" =~ ^[0-9]+$ ]]; then
            echo "error"
        elif [[ ! "$numEnd" =~ ^[0-9]+$ ]]; then
            echo "error"
        else
            echo
            local line
            line=$(awk -F: 'BEGIN { ORS=":" }; { print $1 }' "$tName.attr")
            echo "$line"
            sed -n "${numStart},${numEnd}p" "$tName"
            echo
        fi
    }

    echo "Enter your table name:"
    read -r tName
    if ! [[ -e "$tName" && -e "$tName.attr" ]]; then
        echo "Table doesn't exist."
        return
    fi
    echo
    echo "Enter your option"
    echo "  1) select all"
    echo "  2) select by line number"
    echo "  3) select from line to line"
    echo "  0) Exit"
    echo -n ": "
    read -r option
    case "$option" in
        1) selectAll ;;
        2) selectById ;;
        3) selectFromTo ;;
        *) echo "error" ;;
    esac
}

# ----------------------------------------------------------------------------- table: update
update_table_rows() {
    local tName
    read -rp "Enter table name: " tName

    if ! [[ -e "$tName" && -e "$tName.attr" ]]; then
        echo "Error: table '$tName' does not exist."
        return
    fi

    # Find primary key column
    local pkColumn pkColumnNum
    pkColumn=$(awk -F: '$3 ~ /PK/ { print $1; exit }' "$tName.attr")
    
    if [[ -z "$pkColumn" ]]; then
        echo "Error: table '$tName' does not have a primary key column."
        return
    fi

    # Find primary key column number
    local colNum=1
    while IFS= read -r line; do
        local cName
        cName=$(echo "$line" | awk -F: '{ print $1 }')
        if [[ "$cName" == "$pkColumn" ]]; then
            pkColumnNum=$colNum
            break
        fi
        ((colNum++))
    done < "$tName.attr"

    # Ask for row ID (primary key value)
    local rowId
    read -rp "Enter the ID (PRIMARY KEY) value: " rowId

    # Find the row number with this ID
    local rowNum
    rowNum=$(awk -F: -v pk="$pkColumnNum" -v id="$rowId" '$pk == id {print NR; exit}' "$tName")
    
    if [[ -z "$rowNum" ]]; then
        echo "Error: no record found with $pkColumn = '$rowId'"
        return
    fi

    # Display the row
    echo "Current row:"
    local headerLine
    headerLine=$(awk -F: 'BEGIN { ORS=":" } { print $1 }' "$tName.attr")
    echo "$headerLine"
    sed -n "${rowNum}p" "$tName"
    echo

    # Ask for column name to update
    local column_
    read -rp "Enter column name to update: " column_

    local colNumber
    colNumber=$(awk 'END { print NR }' "$tName.attr")
    local found=false

    local i=1
    while ((i <= colNumber)); do
        local validColumnName columnType columnPK
        validColumnName=$(awk -F: 'NR == '"$i"' { print $1 }' "$tName.attr")
        columnType=$(awk -F: 'NR == '"$i"' { print $2 }' "$tName.attr")
        columnPK=$(awk -F: 'NR == '"$i"' { print $3 }' "$tName.attr")

        if [[ "$column_" == "$validColumnName" ]]; then
            found=true

            # Get current value from the row
            local currentValue
            currentValue=$(sed -n "${rowNum}p" "$tName" | awk -F: '{print $'"$i"'}')
            echo "Current value: $currentValue"

            # Ask for new value
            local newValue
            read -rp "Enter new value: " newValue
            if [[ -z "$newValue" ]]; then
                echo "Error: value cannot be empty"
                return 1
            fi

            # Validate type
            if [[ "$columnType" == "int" ]]; then
                if [[ ! "$newValue" =~ ^[0-9]+$ ]]; then
                    echo "Error: numbers only for int column"
                    return 1
                fi
            elif [[ "$columnType" == "varchar" ]]; then
                if [[ ! "$newValue" =~ ^[A-Za-z]+$ ]]; then
                    echo "Error: letters only for varchar column"
                    return 1
                fi
            fi

            # Check uniqueness for primary key
            if [[ "$columnPK" == "PK" ]]; then
                while IFS= read -r existingVal; do
                    if [[ "$newValue" == "$existingVal" && "$newValue" != "$currentValue" ]]; then
                        echo "Error: primary key must be unique"
                        return 1
                    fi
                done < <(awk -F: '{ print $'"$i"' }' "$tName")
            fi

            sed -i '' "${rowNum}s/^.*$/$(sed -n "${rowNum}p" "$tName" | awk -F: -v col="$i" -v newVal="$newValue" 'BEGIN{OFS=":"} {$col=newVal; print}')/" "$tName"
            
            echo "Row updated successfully."
            return
        fi
        ((i++))
    done

    if ! $found; then
        echo "Error: column '$column_' not found"
    fi
}

# ----------------------------------------------------------------------------- table: delete rows
delete_from_table_rows() {
    local tName option
    deleteAll() {
        sed -i '' '1,$d' "$tName"
    }

    deleteById() {
        echo "Enter your line number:"
        read -r number_
        if [[ ! "$number_" =~ ^[0-9]+$ ]]; then
            echo "error"
        else
            sed -i '' "${number_}d" "$tName"
        fi
    }

    deleteFromTo() {
        read -rp "Enter your start line number:" numStart
        read -rp "Enter your end line number:" numEnd
        if [[ ! "$numStart" =~ ^[0-9]+$ ]]; then
            echo "error"
        elif [[ ! "$numEnd" =~ ^[0-9]+$ ]]; then
            echo "error"
        else
            sed -i '' "${numStart},${numEnd}d" "$tName"
        fi
    }

    echo "Enter your table name:"
    read -r tName
    if ! [[ -e "$tName" && -e "$tName.attr" ]]; then
        echo "Table not exist"
        return
    fi
    echo
    echo "Enter your option"
    echo "  1) Delete all"
    echo "  2) Delete by line number"
    echo "  3) Delete from line to line"
    echo "  0) Exit"
    read -rp ": " option
    case "$option" in
        1) deleteAll ;;
        2) deleteById ;;
        3) deleteFromTo ;;
        0) return ;;
        *) echo "Wrong Answer" ;;
    esac
}

# ----------------------------------------------------------------------------- entry
export -f menu 2>/dev/null || true

menu
