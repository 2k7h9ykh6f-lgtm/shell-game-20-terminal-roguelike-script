#!/usr/bin/env bash

GRID_COLS=3
GRID_ROWS=3
ROOM_MIN=4
FOV=8
AGGRO_DIST=100

declare -a MAP SEEN
declare -A ITEMS_MAP
declare -A ENEMY_MAP

declare -a EX EY EHP ET
declare -a INV

px=0; py=0
hp=40; max_hp=40
xp=0; xp_next=50; player_lvl=1
base_dmg=3; weapon_name="Fists"
gold=0; depth=1
score=0; turn_count=0
exit_x=0; exit_y=0
status_msg="Bump enemies to ATTACK! Find > to descend."
last_target_info=""
is_shop=0

declare -a LEGEND_TEXT=(
    "  \033[1;37m--- LEGEND ---\033[0m"
    " \033[1;33m@\033[0m Player"
    " \033[1;31mg\033[0m Goblin"
    " \033[1;32mO\033[0m Ogre"
    " \033[1;32m!\033[0m Potion (Heal)"
    " \033[1;36m?\033[0m Scroll (Magic)"
    " \033[1;33m$\033[0m Gold"
    " \033[1;37m†\033[0m Weapon"
    " \033[1;36m>\033[0m Stairs"
    " \033[34m#\033[0m Wall"
    " \033[90m.\033[0m Floor"
)

cleanup() { 
    stty sane 2>/dev/null
    printf "\033[?25h\033[0m"
    clear
    echo "Game Over. Final Score: $gold Gold | Lvl $player_lvl | Depth $depth"
}
trap cleanup EXIT INT TERM

rand() {
    local min=$1; local max=$2
    if [[ -z "$min" || -z "$max" || $max -le $min ]]; then echo "$min"
    else echo $(( min + (RANDOM % (max - min + 1)) )); fi
}

log() { status_msg="$1"; }

gen_shop() {
    is_shop=1
    MAP=(); SEEN=(); EX=(); EY=(); EHP=(); ET=()
    unset ITEMS_MAP; declare -gA ITEMS_MAP
    unset ENEMY_MAP; declare -gA ENEMY_MAP
    
    for ((i=0; i<W*H; i++)); do MAP[i]="#"; SEEN[i]=0; done
    
    local sx=$((W/2 - 5)); local sy=$((H/2 - 4))
    for ((y=sy; y<sy+8; y++)); do
        for ((x=sx; x<sx+10; x++)); do MAP[$((y*W+x))]="."; done
    done
    
    px=$((sx+2)); py=$((sy+4))
    exit_x=$((sx+8)); exit_y=$((sy+4))
    MAP[$((exit_y*W+exit_x))]=">"
    
    ITEMS_MAP["$((sx+2)),$((sy+2))"]="!"
    ITEMS_MAP["$((sx+5)),$((sy+2))"]="?"
    ITEMS_MAP["$((sx+8)),$((sy+2))"]="t"
    
    log "MERCHANT: 'Potion(50g), Scroll(80g), Sword(150g)'"
}

gen_level() {
    if (( depth % 5 == 0 )); then gen_shop; return; fi

    is_shop=0
    MAP=(); SEEN=(); EX=(); EY=(); EHP=(); ET=()
    unset ITEMS_MAP; declare -gA ITEMS_MAP
    unset ENEMY_MAP; declare -gA ENEMY_MAP
    
    for ((i=0; i<W*H; i++)); do MAP[i]="#"; SEEN[i]=0; done
    
    local zone_w=$((W / GRID_COLS)); local zone_h=$((H / GRID_ROWS))
    local -a RX RY
    
    for ((r=0; r<GRID_ROWS; r++)); do
        for ((c=0; c<GRID_COLS; c++)); do
            local idx=$((r * GRID_COLS + c))
            local rw=$(rand $ROOM_MIN $((zone_w - 2)))
            local rh=$(rand $ROOM_MIN $((zone_h - 2)))
            local rx=$(( (c * zone_w) + 1 ))
            local ry=$(( (r * zone_h) + 1 ))
            
            for ((yy=ry; yy<ry+rh; yy++)); do
                for ((xx=rx; xx<rx+rw; xx++)); do MAP[$((yy*W+xx))]="."; done
            done
            RX[$idx]=$((rx + rw/2)); RY[$idx]=$((ry + rh/2))
            
            if (( c > 0 )); then
                local prev=$((idx - 1))
                for ((x=RX[prev]; x<=RX[idx]; x++)); do MAP[${RY[idx]}*W+x]="."; done
            fi
            if (( r > 0 )); then
                local above=$((idx - GRID_COLS))
                for ((y=RY[above]; y<=RY[idx]; y++)); do MAP[y*W+${RX[idx]}]="."; done
            fi
        done
    done

    px=${RX[0]}; py=${RY[0]}
    local total_rooms=$((GRID_COLS * GRID_ROWS))
    local goal_idx=$(rand 1 $((total_rooms - 1)))
    exit_x=${RX[$goal_idx]}; exit_y=${RY[$goal_idx]}
    MAP[$((exit_y*W+exit_x))]=">"
    
    local enemy_count=0
    for ((i=0; i<15; i++)); do
        local tx=$(rand 1 $((W-2))); local ty=$(rand 1 $((H-2)))
        local cell="${MAP[$((ty*W+tx))]}"
        
        if [[ "$cell" == "." && -z "${ENEMY_MAP["$tx,$ty"]}" && ($tx != $px || $ty != $py) && ($tx != $exit_x || $ty != $exit_y) ]]; then
            EX+=($tx); EY+=($ty)
            ENEMY_MAP["$tx,$ty"]=$enemy_count
            
            local new_hp=0
            if (( $(rand 1 10) > 8 )); then
                new_hp=$((15 + depth * 3)); ET+=("O")
            else
                new_hp=$((8 + depth)); ET+=("g")
            fi
            if (( new_hp > 60 )); then new_hp=60; fi
            EHP+=($new_hp)
            ((enemy_count++))
        fi
    done
    
    for ((i=0; i<8; i++)); do
        local ix=$(rand 1 $((W-2))); local iy=$(rand 1 $((H-2)))
        if [[ "${MAP[$((iy*W+ix))]}" == "." ]]; then
            local r=$(rand 1 100)
            if (( r < 40 )); then ITEMS_MAP["$ix,$iy"]="$"
            elif (( r < 70 )); then ITEMS_MAP["$ix,$iy"]="!"
            elif (( r < 85 )); then ITEMS_MAP["$ix,$iy"]="?"
            else ITEMS_MAP["$ix,$iy"]="t"; fi
        fi
    done
    
    last_target_info="" 
}

draw() {
    local out=$'\033[H'
    
    local pot_count=0
    local scroll_count=0
    for item in "${INV[@]}"; do
        [[ "$item" == "!" ]] && ((pot_count++))
        [[ "$item" == "?" ]] && ((scroll_count++))
    done

    local min_x=$((px - FOV)); ((min_x < 0)) && min_x=0
    local max_x=$((px + FOV)); ((max_x >= W)) && max_x=$((W-1))
    local min_y=$((py - FOV)); ((min_y < 0)) && min_y=0
    local max_y=$((py + FOV)); ((max_y >= H)) && max_y=$((H-1))

    for ((y=0; y<H; y++)); do
        local row=""
        for ((x=0; x<W; x++)); do
            local idx=$((y*W+x))
            local visible=0

            if (( is_shop == 1 )); then visible=1;
            elif (( x >= min_x && x <= max_x && y >= min_y && y <= max_y )); then
                local dx=$((x-px)); local dy=$((y-py))
                if (( dx*dx + dy*dy <= FOV*FOV )); then
                    visible=1
                    SEEN[$idx]=1
                fi
            fi

            if (( visible == 1 )); then
                if (( x == px && y == py )); then
                    row+=$'\033[1;33m@\033[0m'
                elif [[ -n "${ENEMY_MAP["$x,$y"]}" ]]; then
                    local e_idx=${ENEMY_MAP["$x,$y"]}
                    if [[ "${ET[$e_idx]}" == "O" ]]; then row+=$'\033[1;32mO\033[0m'; else row+=$'\033[1;31mg\033[0m'; fi
                elif [[ -n "${ITEMS_MAP["$x,$y"]}" ]]; then
                    local it="${ITEMS_MAP["$x,$y"]}"
                    if [[ "$it" == "!" ]]; then row+=$'\033[1;32m!\033[0m'
                    elif [[ "$it" == "$" ]]; then row+=$'\033[1;33m$\033[0m'
                    elif [[ "$it" == "?" ]]; then row+=$'\033[1;36m?\033[0m'
                    else row+=$'\033[1;37m†\033[0m'; fi
                else
                    local c="${MAP[$idx]}"
                    if [[ "$c" == ">" ]]; then row+=$'\033[1;36m>\033[0m';
                    elif [[ "$c" == "." ]]; then row+=$'\033[90m.\033[0m';
                    else row+=$'\033[34m#\033[0m'; fi
                fi
            elif (( SEEN[idx] == 1 )); then
                local c="${MAP[$idx]}"
                if [[ "$c" == "." ]]; then row+=$'\033[30m.\033[0m';
                elif [[ "$c" == ">" ]]; then row+=$'\033[36m>\033[0m';
                else row+=$'\033[34m#\033[0m'; fi
            else
                row+=" "
            fi
        done
        
        row+="  \033[1;30m|\033[0m"
        if [[ -n "${LEGEND_TEXT[$y]}" ]]; then
            row+="${LEGEND_TEXT[$y]}"
        fi
        
        out+="$row"$'\n'
    done
    
    printf "%b" "$out"
    
    local display_hp=$hp; (( display_hp < 0 )) && display_hp=0
    printf "\033[1;37mHP: \033[1;32m%-2d/%-2d \033[1;37m| Lvl: \033[1;35m%-2d \033[1;37m| XP: \033[1;34m%-3d/%-3d \033[1;37m| Wep: \033[1;31m%s (%d)\033[K\n" \
           "$display_hp" "$max_hp" "$player_lvl" "$xp" "$xp_next" "$weapon_name" "$base_dmg"
    
    printf "\033[1;37mGold: \033[1;33m%-4d \033[1;37m| \033[1;32mPotions: %d \033[1;37m| \033[1;36mScrolls: %d \033[1;37m| \033[1;31m%s\033[K\n" \
           "$gold" "$pot_count" "$scroll_count" "${last_target_info}"
    
    if (( is_shop == 1 )); then
        printf "\033[1;36m[SHOP] Bump items to BUY!  > Exit Shop\033[0m\033[K\n"
    else
        printf "\033[1;36m[WASD] Move  [P] Potion  [M] Magic Scroll  [Q] Quit  Depth: %d\033[0m\033[K\n" "$depth"
    fi
    printf "\033[1;37m> %-70s\033[0m\033[K" "$status_msg"
}

level_up_check() {
    if (( xp >= xp_next )); then
        xp=$((xp - xp_next))
        xp_next=$((xp_next * 12 / 10))
        player_lvl=$((player_lvl + 1))
        max_hp=$((max_hp + 5))
        hp=$max_hp
        base_dmg=$((base_dmg + 1))
        log "LEVEL UP! You are now Lvl $player_lvl."
    fi
}

cast_magic() {
    if (( is_shop == 1 )); then log "No magic in the shop!"; return; fi
    local has_scroll=0
    for i in "${!INV[@]}"; do
        if [[ "${INV[$i]}" == "?" ]]; then
            unset 'INV[$i]'; INV=("${INV[@]}"); has_scroll=1; break
        fi
    done
    
    if (( has_scroll == 0 )); then log "No Magic Scrolls!"; return; fi
    
    log "Used Scroll! CHAIN LIGHTNING hits all visible enemies!"
    
    for i in "${!EX[@]}"; do
        (( EHP[i] <= 0 )) && continue
        local dx=$((px-EX[i])); local dy=$((py-EY[i]))
        if (( dx*dx + dy*dy <= FOV*FOV )); then
            local dmg=20
            EHP[i]=$((EHP[i]-dmg))
            if (( EHP[i] <= 0 )); then
                unset ENEMY_MAP["${EX[i]},${EY[i]}"]
                xp=$((xp + 15))
            fi
        fi
    done
    level_up_check
}

handle_item() {
    local it=$1; local cost=0; local is_buy=0
    if (( is_shop == 1 )); then
        is_buy=1
        case "$it" in "!") cost=50 ;; "?") cost=80 ;; "t") cost=150 ;; *) cost=0 ;; esac
        if (( gold < cost )); then log "Too expensive! Need $cost Gold."; return 0; fi
    fi

    if [[ "$it" == "!" ]]; then
         if (( ${#INV[@]} < 6 )); then INV+=("!"); ((is_buy)) && gold=$((gold-cost)); return 1;
         else log "Bag Full!"; return 0; fi
    elif [[ "$it" == "?" ]]; then
         if (( ${#INV[@]} < 6 )); then INV+=("?"); ((is_buy)) && gold=$((gold-cost)); return 1;
         else log "Bag Full!"; return 0; fi
    elif [[ "$it" == "t" ]]; then
         base_dmg=$((base_dmg + 2))
         weapon_name="Sword +$((base_dmg - 3))"
         ((is_buy)) && gold=$((gold-cost))
         log "Equipped Better Weapon!"; return 1
    elif [[ "$it" == "$" ]]; then
         local amt=$(rand 10 30); gold=$((gold+amt)); log "Got $amt Gold!"; return 1
    fi
    return 0
}

move_player() {
    local nx=$((px + $1)); local ny=$((py + $2))
    local idx=$((ny*W+nx))
    
    if (( nx < 0 || nx >= W || ny < 0 || ny >= H )); then return; fi
    if [[ "${MAP[$idx]}" == "#" ]]; then return; fi

    if [[ -n "${ENEMY_MAP["$nx,$ny"]}" && is_shop -eq 0 ]]; then
        local e_idx=${ENEMY_MAP["$nx,$ny"]}
        
        local dmg=$(( base_dmg + $(rand 0 3) ))
        local is_crit=0
        if (( $(rand 1 4) == 4 )); then dmg=$((dmg * 2)); is_crit=1; fi
        
        EHP[$e_idx]=$((EHP[e_idx]-dmg))
        local name="Goblin"; [[ "${ET[$e_idx]}" == "O" ]] && name="Ogre"
        last_target_info="TARGET: $name [${EHP[$e_idx]} HP]"

        if (( EHP[$e_idx] <= 0 )); then
            log "VICTORY! Killed $name (+$((10 * depth)) XP)."
            last_target_info="" 
            unset ENEMY_MAP["$nx,$ny"]
            gold=$((gold + $(rand 5 15)))
            xp=$((xp + 10 * depth))
            level_up_check
            return
        fi

        local dir_x=$((nx - px)); local dir_y=$((ny - py))
        local kx=$((nx + dir_x * 2)); local ky=$((ny + dir_y * 2))
        
        if (( kx > 0 && kx < W-1 && ky > 0 && ky < H-1 )); then
            if [[ "${MAP[$((ky*W+kx))]}" == "." && -z "${ENEMY_MAP["$kx,$ky"]}" ]]; then
                unset ENEMY_MAP["$nx,$ny"]
                EX[$e_idx]=$kx; EY[$e_idx]=$ky
                ENEMY_MAP["$kx,$ky"]=$e_idx
                if (( is_crit == 1 )); then log "CRIT! Launched $name back!"; 
                else log "SLAM! $name flew back! (${EHP[$e_idx]} HP left)"; fi
            else
                local bonus=3
                EHP[$e_idx]=$((EHP[e_idx]-bonus))
                last_target_info="TARGET: $name [${EHP[$e_idx]} HP]" 
                log "CRASH! Smashed into wall! (${EHP[$e_idx]} HP left)";
            fi
        else
            local bonus=3
            EHP[$e_idx]=$((EHP[e_idx]-bonus))
            last_target_info="TARGET: $name [${EHP[$e_idx]} HP]"
            log "CRASH! Smashed into wall! (${EHP[$e_idx]} HP left)";
        fi
        return
    fi

    if [[ -n "${ITEMS_MAP["$nx,$ny"]}" ]]; then
        handle_item "${ITEMS_MAP["$nx,$ny"]}"
        if (( $? == 1 )); then
            unset ITEMS_MAP["$nx,$ny"]
             px=$nx; py=$ny
        fi
        return
    fi
    
    px=$nx; py=$ny
    
    if [[ "${MAP[$idx]}" == ">" ]]; then
        depth=$((depth+1)); gen_level; log "Descended to Depth $depth!"
    fi
}

enemy_turn() {
    if (( is_shop == 1 )); then return; fi
    for i in "${!EX[@]}"; do
        (( EHP[i] <= 0 )) && continue
        
        local ex=${EX[$i]}; local ey=${EY[$i]}
        local dx=$((px-ex)); local dy=$((py-ey))
        local dist=$((dx*dx + dy*dy))
        
        if (( dist <= 2 )); then
            local dmg=0
            if [[ "${ET[$i]}" == "O" ]]; then dmg=$(rand 3 5); else dmg=$(rand 1 2); fi
            hp=$((hp-dmg))
            log "The ${ET[$i]} hits you for $dmg!"
        elif (( dist < AGGRO_DIST )); then
            local mx=0; local my=0
            ((dx > 0)) && mx=1; ((dx < 0)) && mx=-1
            ((dy > 0)) && my=1; ((dy < 0)) && my=-1
            
            local move_ok=0
            local nx=$ex; local ny=$ey
            
            local tx=$((ex+mx))
            if (( mx != 0 )); then
                if [[ "${MAP[$((ey*W+tx))]}" == "." && -z "${ENEMY_MAP["$tx,$ey"]}" && ($tx != $px || $ey != $py) ]]; then
                    nx=$tx; move_ok=1
                fi
            fi
            if (( move_ok == 0 && my != 0 )); then
                local ty=$((ey+my))
                if [[ "${MAP[$((ty*W+ex))]}" == "." && -z "${ENEMY_MAP["$ex,$ty"]}" && ($ex != $px || $ty != $py) ]]; then
                    ny=$ty; move_ok=1
                fi
            fi
            if (( move_ok == 0 && dist < 25 )); then
                local wx=$((ex + (RANDOM%3 - 1)))
                local wy=$((ey + (RANDOM%3 - 1)))
                if [[ "${MAP[$((wy*W+wx))]}" == "." && -z "${ENEMY_MAP["$wx,$wy"]}" && ($wx != $px || $wy != $py) ]]; then
                    nx=$wx; ny=$wy; move_ok=1
                fi
            fi
            
            if (( move_ok == 1 )); then
                unset ENEMY_MAP["$ex,$ey"]
                EX[$i]=$nx; EY[$i]=$ny
                ENEMY_MAP["$nx,$ny"]=$i
            fi
        fi
    done
}

stty -echo -icanon min 1 time 0 2>/dev/null
printf "\033[?25l"
cols=$(tput cols 2>/dev/null || echo 80)
lines=$(tput lines 2>/dev/null || echo 24)
W=$(( cols < 80 ? cols - 22 : 80 - 22 ))
H=$(( lines < 24 ? lines - 5 : 21 ))

gen_level

while :; do
    draw
    if ((hp <= 0)); then
        read -rn1
        break
    fi

    while read -rsn1 -t 0.001 junk; do :; done
    IFS= read -rsn1 key
    case "$key" in
        w|W) move_player 0 -1 ;;
        s|S) move_player 0 1 ;;
        a|A) move_player -1 0 ;;
        d|D) move_player 1 0 ;;
        p|P) 
             used=0
             for i in "${!INV[@]}"; do
                 if [[ "${INV[$i]}" == "!" ]]; then
                     unset 'INV[$i]'; INV=("${INV[@]}")
                     hp=$((hp + 15)); [[ $hp -gt $max_hp ]] && hp=$max_hp
                     log "Glug glug. HP: $hp"; used=1; break
                 fi
             done
             [[ $used -eq 0 ]] && log "No potions!" ;;
        m|M) cast_magic ;;
        q|Q) break ;;
    esac
    enemy_turn
done